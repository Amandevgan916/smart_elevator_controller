module TopModule (
    input  wire       clk,
    input  wire       rst,
    input  wire       emergency,
    input  wire       door_obstruct,
    input  wire [4:0] floor_req,
    input  wire [3:0] call_up,
    input  wire [3:0] call_dn,
    output wire       motor_up,
    output wire       motor_dn,
    output wire       door_open,
    output wire       door_opening,
    output wire       door_closing,
    output wire       emergency_led,
    output wire [2:0] current_floor,
    output reg  [6:0] seg_floor
);

    localparam DOOR_OPEN_CYCLES = 8;
    localparam FLOORS_PER_CYCLE = 1;
    localparam NUM_FLOORS       = 5;

    ElevatorController #(
        .DOOR_OPEN_CYCLES (DOOR_OPEN_CYCLES),
        .FLOORS_PER_CYCLE (FLOORS_PER_CYCLE),
        .NUM_FLOORS       (NUM_FLOORS)
    ) u_elevator (
        .clk           (clk),
        .rst           (rst),
        .emergency     (emergency),
        .door_obstruct (door_obstruct),
        .floor_req     (floor_req),
        .call_up       (call_up),
        .call_dn       (call_dn),
        .motor_up      (motor_up),
        .motor_dn      (motor_dn),
        .door_open     (door_open),
        .door_opening  (door_opening),
        .door_closing  (door_closing),
        .emergency_led (emergency_led),
        .current_floor (current_floor)
    );

    always @(*) begin
        case (current_floor)
            3'd0: seg_floor = 7'b1000000;
            3'd1: seg_floor = 7'b1111001;
            3'd2: seg_floor = 7'b0100100;
            3'd3: seg_floor = 7'b0110000;
            3'd4: seg_floor = 7'b0011001;
            default: seg_floor = 7'b1111111;
        endcase
    end

endmodule