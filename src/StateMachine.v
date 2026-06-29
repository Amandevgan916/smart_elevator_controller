// StateMachine.v
// 7-state FSM for Smart Elevator Controller
// Two-always-block pattern: sequential state register + combinational next-state/output

module StateMachine (
    input  wire       clk,
    input  wire       rst,
    input  wire       emergency,
    input  wire       req_pending,      // From RequestManager
    input  wire       req_at_current,   // From RequestManager
    input  wire       floor_reached,    // From MotorController
    input  wire       door_seq_done,    // From DoorController
    input  wire [2:0] current_floor,    // From MotorController
    input  wire [2:0] next_floor,       // From RequestManager
    output reg        move_up,          // To MotorController
    output reg        move_dn,          // To MotorController
    output reg        motor_inhibit,    // To MotorController (safety interlock)
    output reg        door_cmd_open,    // To DoorController
    output reg        dir_up,           // To RequestManager (current direction)
    output reg        emergency_led     // To TopModule
);

    // FSM state encoding
    localparam S_IDLE         = 3'd0;
    localparam S_MOVING_UP    = 3'd1;
    localparam S_MOVING_DN    = 3'd2;
    localparam S_DOOR_OPENING = 3'd3;
    localparam S_DOOR_OPEN    = 3'd4;
    localparam S_DOOR_CLOSING = 3'd5;
    localparam S_EMERGENCY    = 3'd6;

    reg [2:0] state, next_state;

    // --- Always Block 1: State Register (Sequential) ---
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= S_IDLE;
        else
            state <= next_state;
    end

    // --- Always Block 2: Next-State Logic (Combinational) ---
    always @(*) begin
        next_state = state; // Default: hold state

        // Emergency overrides everything except reset
        if (emergency && state != S_EMERGENCY)
            next_state = S_EMERGENCY;
        else begin
            case (state)
                S_IDLE: begin
                    if (req_at_current)
                        next_state = S_DOOR_OPENING;
                    else if (req_pending && next_floor > current_floor)
                        next_state = S_MOVING_UP;
                    else if (req_pending && next_floor < current_floor)
                        next_state = S_MOVING_DN;
                end

                S_MOVING_UP: begin
                    if (floor_reached)
                        next_state = S_DOOR_OPENING;
                    else if (!req_pending)
                        next_state = S_IDLE;
                end

                S_MOVING_DN: begin
                    if (floor_reached)
                        next_state = S_DOOR_OPENING;
                    else if (!req_pending)
                        next_state = S_IDLE;
                end

                S_DOOR_OPENING: next_state = S_DOOR_OPEN;

                S_DOOR_OPEN: begin
                    if (door_seq_done)
                        next_state = S_DOOR_CLOSING;
                end

                S_DOOR_CLOSING: begin
                    if (door_seq_done)
                        next_state = S_IDLE;
                end

                S_EMERGENCY: begin
                    if (rst)
                        next_state = S_IDLE;
                end

                default: next_state = S_IDLE;
            endcase
        end
    end

    // --- Always Block 3: Output Logic (Combinational, Moore machine) ---
    always @(*) begin
        // Safe defaults
        move_up       = 1'b0;
        move_dn       = 1'b0;
        motor_inhibit = 1'b1; // Motor off by default (safe)
        door_cmd_open = 1'b0;
        emergency_led = 1'b0;

        case (state)
            S_IDLE: begin
                motor_inhibit = 1'b1;
            end

            S_MOVING_UP: begin
                move_up       = 1'b1;
                motor_inhibit = 1'b0; // Release interlock
            end

            S_MOVING_DN: begin
                move_dn       = 1'b1;
                motor_inhibit = 1'b0;
            end

            S_DOOR_OPENING: begin
                door_cmd_open = 1'b1;
                motor_inhibit = 1'b1;
            end

            S_DOOR_OPEN: begin
                motor_inhibit = 1'b1;
            end

            S_DOOR_CLOSING: begin
                motor_inhibit = 1'b1;
            end

            S_EMERGENCY: begin
                motor_inhibit = 1'b1;
                emergency_led = 1'b1;
            end
        endcase
    end

    // --- Direction register: latches last movement direction ---
    // Used by RequestManager for SCAN scheduling
    always @(posedge clk or posedge rst) begin
        if (rst)
            dir_up <= 1'b1; // Default direction: up
        else if (state == S_MOVING_UP)
            dir_up <= 1'b1;
        else if (state == S_MOVING_DN)
            dir_up <= 1'b0;
        // Hold last direction otherwise (SCAN continues in same direction)
    end

endmodule