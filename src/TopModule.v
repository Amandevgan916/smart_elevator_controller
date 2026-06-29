// TopModule.v
// FPGA top-level: pin-facing ports + ElevatorController instantiation
// Includes 7-segment display encoder for current floor

module TopModule (
    input  wire       clk,            // System clock (50MHz typical)
    input  wire       rst,            // Active-high synchronous reset
    input  wire       emergency,      // Emergency stop button
    input  wire       door_obstruct,  // Door obstruction sensor

    // Inside-cabin floor request buttons (one per floor)
    input  wire [4:0] floor_req,      // floor_req[0]=GF, [1]=F1 ... [4]=F4

    // Hall call buttons (outside elevator)
    input  wire [3:0] call_up,        // call_up[0]=GF_up ... [3]=F3_up
    input  wire [3:0] call_dn,        // call_dn[0]=F1_dn ... [3]=F4_dn

    // Motor drive outputs
    output wire       motor_up,       // Drive motor upward
    output wire       motor_dn,       // Drive motor downward

    // Door status outputs
    output wire       door_open,      // Door is open (or opening)
    output wire       door_opening,   // Door actively opening
    output wire       door_closing,   // Door actively closing

    // Status indicators
    output wire       emergency_led,  // Emergency state indicator
    output wire [2:0] current_floor,  // Raw floor number (for logic/debug)

    // 7-segment display (active-low, common-anode)
    // Segments: gfedcba
    output reg  [6:0] seg_floor       // Displays current floor digit 0-4
);

    // --- Parameter definitions ---
    // Override these for simulation (small values) or synthesis (real timing)
    localparam DOOR_OPEN_CYCLES = 8;   // Clock cycles door stays open
    localparam FLOORS_PER_CYCLE = 1;   // Clock cycles to travel one floor
    localparam NUM_FLOORS       = 5;

    // --- ElevatorController instantiation ---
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
            3'd0: seg_floor = 7'b1000000; // 0: all segments except g
            3'd1: seg_floor = 7'b1111001; // 1: b, c
            3'd2: seg_floor = 7'b0100100; // 2: a, b, g, e, d
            3'd3: seg_floor = 7'b0110000; // 3: a, b, g, c, d
            3'd4: seg_floor = 7'b0011001; // 4: f, g, b, c
            default: seg_floor = 7'b1111111; // Blank display
        endcase
    end

endmodule