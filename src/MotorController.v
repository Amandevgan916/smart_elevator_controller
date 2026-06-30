module MotorController #(
    parameter NUM_FLOORS       = 5,
    parameter FLOORS_PER_CYCLE = 1
)(
    input  wire       clk,
    input  wire       rst,
    input  wire       move_up,
    input  wire       move_dn,
    input  wire       motor_inhibit,
    input  wire [2:0] target_floor,
    output reg  [2:0] current_floor,
    output reg        motor_up,
    output reg        motor_dn,
    output reg        floor_reached
);

    reg [2:0] move_timer;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_floor <= 3'd0;
            move_timer    <= 3'd0;
            motor_up      <= 1'b0;
            motor_dn      <= 1'b0;
            floor_reached <= 1'b0;
        end else begin
            floor_reached <= 1'b0;

            if (motor_inhibit) begin
                motor_up   <= 1'b0;
                motor_dn   <= 1'b0;
                move_timer <= 3'd0;

            end else if (move_up && current_floor < (NUM_FLOORS - 1)) begin
                motor_up <= 1'b1;
                motor_dn <= 1'b0;

                if (move_timer == FLOORS_PER_CYCLE - 1) begin
                    move_timer    <= 3'd0;
                    current_floor <= current_floor + 1'd1;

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
                motor_up   <= 1'b0;
                motor_dn   <= 1'b0;
                move_timer <= 3'd0;
            end
        end
    end

endmodule