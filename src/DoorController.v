// DoorController.v
// Timer-based door open / hold / close sequencer
// StateMachine drives door_cmd; this module owns the timing

module DoorController #(
    parameter DOOR_OPEN_CYCLES = 8  // Clock cycles door stays open
)(
    input  wire clk,
    input  wire rst,
    input  wire door_cmd_open,   // From StateMachine: begin open sequence
    input  wire door_obstruct,   // Obstruction sensor: resets hold timer
    input  wire emergency,       // Force door closed immediately
    output reg  door_open,       // Physical door open signal (1 = open)
    output reg  door_opening,    // Door is in opening phase
    output reg  door_closing,    // Door is in closing phase
    output reg  door_seq_done    // Pulse: full open→close sequence complete
);

    // Door FSM states
    localparam S_CLOSED  = 2'd0;
    localparam S_OPENING = 2'd1;
    localparam S_OPEN    = 2'd2;
    localparam S_CLOSING = 2'd3;

    reg [1:0]  door_state;
    reg [1:0]  door_next;
    reg [3:0]  hold_timer;   // Counts down while door is open

    // State register
    always @(posedge clk or posedge rst) begin
        if (rst || emergency) begin
            door_state <= S_CLOSED;
            hold_timer <= 4'd0;
        end else begin
            door_state <= door_next;

            // Hold timer: load when entering S_OPEN, count down while open
            if (door_state == S_OPENING && door_next == S_OPEN)
                hold_timer <= DOOR_OPEN_CYCLES - 1;
            else if (door_state == S_OPEN) begin
                if (door_obstruct)
                    hold_timer <= DOOR_OPEN_CYCLES - 1; // Reset timer on obstruction
                else if (hold_timer != 4'd0)
                    hold_timer <= hold_timer - 1'd1;
            end
        end
    end

    // Next-state logic
    always @(*) begin
        door_next = door_state;
        case (door_state)
            S_CLOSED:  if (door_cmd_open)    door_next = S_OPENING;
            S_OPENING:                        door_next = S_OPEN;    // 1-cycle open phase
            S_OPEN:    if (hold_timer == 4'd0 && !door_obstruct)
                                              door_next = S_CLOSING;
            S_CLOSING:                        door_next = S_CLOSED;  // 1-cycle close phase
            default:                          door_next = S_CLOSED;
        endcase
    end

    // Output logic
    always @(*) begin
        door_open     = (door_state == S_OPEN || door_state == S_OPENING);
        door_opening  = (door_state == S_OPENING);
        door_closing  = (door_state == S_CLOSING);
        door_seq_done = (door_state == S_CLOSING); // High for 1 cycle as door closes
    end

endmodule