// MotorController.v
// Tracks current floor, drives motor direction signals,
// generates floor_reached pulse when target is reached

module MotorController #(
    parameter NUM_FLOORS       = 5,  // Floors 0 to 4
    parameter FLOORS_PER_CYCLE = 1   // Clock cycles to move one floor
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       move_up,       // From StateMachine: command to move up
    input  wire       move_dn,       // From StateMachine: command to move down
    input  wire       motor_inhibit, // From StateMachine: door open or emergency
    input  wire [2:0] target_floor,  // From RequestManager: destination
    output reg  [2:0] current_floor, // Current floor position (0–4)
    output reg        motor_up,      // Physical motor up signal
    output reg        motor_dn,      // Physical motor down signal
    output reg        floor_reached  // 1-cycle pulse: arrived at target
);

    reg [2:0] move_timer; // Counts cycles per floor step

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_floor <= 3'd0;
            move_timer    <= 3'd0;
            motor_up      <= 1'b0;
            motor_dn      <= 1'b0;
            floor_reached <= 1'b0;
        end else begin
            floor_reached <= 1'b0; // Default: no pulse

            if (motor_inhibit) begin
                // Safety interlock: cut motor power
                motor_up   <= 1'b0;
                motor_dn   <= 1'b0;
                move_timer <= 3'd0;

            end else if (move_up && current_floor < (NUM_FLOORS - 1)) begin
                motor_up <= 1'b1;
                motor_dn <= 1'b0;

                if (move_timer == FLOORS_PER_CYCLE - 1) begin
                    move_timer    <= 3'd0;
                    current_floor <= current_floor + 1'd1;

                    // Pulse floor_reached when we land on target
                    if ((current_floor + 1'd1) == target_floor)
                        floor_reached <= 1'b1;
                end else begin
                    move_timer <= move_timer + 1'd1;
                end

            end else if (move_dn && current_floor > 3'd0) begin
                motor_up <= 1'b0;
                motor_dn <= 1'b1;

                if (move_timer == FLOORS_PER_CYCLE - 1) begin
                    move_timer    <= 3'd0;
                    current_floor <= current_floor - 1'd1;

                    if ((current_floor - 1'd1) == target_floor)
                        floor_reached <= 1'b1;
                end else begin
                    move_timer <= move_timer + 1'd1;
                end

            end else begin
                // No movement commanded
                motor_up   <= 1'b0;
                motor_dn   <= 1'b0;
                move_timer <= 3'd0;
            end
        end
    end

endmodule