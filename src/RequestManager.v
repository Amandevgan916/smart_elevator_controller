// RequestManager.v
// Manages floor request queue and computes next target floor
// Uses SCAN scheduling: serve all requests in current direction first

module RequestManager (
    input  wire        clk,
    input  wire        rst,
    input  wire [4:0]  floor_req,      // Internal panel: one-hot bits [4:0] for floors 0-4
    input  wire [3:0]  call_up,        // Up call buttons outside: floors 0-3 can call up
    input  wire [3:0]  call_dn,        // Down call buttons outside: floors 1-4 can call down
    input  wire [2:0]  current_floor,  // Current floor from MotorController
    input  wire        dir_up,         // Current direction from StateMachine (1=up, 0=down)
    input  wire        floor_reached,  // Pulse from MotorController when floor is reached
    input  wire        emergency,      // Clears all requests on emergency
    output reg  [2:0]  next_floor,     // Next target floor to move toward
    output reg         req_pending,    // At least one request is active
    output reg         req_at_current  // Request exists at current floor (trigger door)
);

    // Consolidated request register: bit i = request for floor i
    reg [4:0] req_active;

    // Merge all request sources into req_active
    always @(posedge clk or posedge rst) begin
        if (rst || emergency) begin
            req_active <= 5'b0;
        end else begin
            // Latch new requests (set bits)
            req_active[0] <= req_active[0] | floor_req[0] | call_up[0];
            req_active[1] <= req_active[1] | floor_req[1] | call_up[1] | call_dn[0];
            req_active[2] <= req_active[2] | floor_req[2] | call_up[2] | call_dn[1];
            req_active[3] <= req_active[3] | floor_req[3] | call_up[3] | call_dn[2];
            req_active[4] <= req_active[4] | floor_req[4]              | call_dn[3];

            // Clear request at current floor when elevator arrives
            if (floor_reached)
                req_active[current_floor] <= 1'b0;
        end
    end

    // req_at_current: combinational check
    always @(*) begin
        req_at_current = req_active[current_floor];
    end

    // req_pending: any bit set?
    always @(*) begin
        req_pending = |req_active;
    end

    // SCAN scheduling: next_floor computation (combinational)
    // Priority 1: nearest floor in current direction
    // Priority 2: if nothing ahead, find nearest in reverse direction
    reg [4:0] ahead;
    reg [4:0] behind;
    integer i;

    always @(*) begin
        ahead  = 5'b0;
        behind = 5'b0;

        if (dir_up) begin
            // Floors strictly above current_floor
            for (i = 0; i < 5; i = i + 1) begin
                if (i > current_floor) ahead[i]  = req_active[i];
                if (i < current_floor) behind[i] = req_active[i];
            end
        end else begin
            // Floors strictly below current_floor
            for (i = 0; i < 5; i = i + 1) begin
                if (i < current_floor) ahead[i]  = req_active[i];
                if (i > current_floor) behind[i] = req_active[i];
            end
        end
    end

    // Pick the closest floor from 'ahead', else from 'behind'
    always @(*) begin
        next_floor = current_floor; // Default: stay

        if (dir_up) begin
            // Scan upward first (lowest numbered floor above current)
            if      (ahead[1]) next_floor = 3'd1;
            if      (ahead[2]) next_floor = 3'd2;
            if      (ahead[3]) next_floor = 3'd3;
            if      (ahead[4]) next_floor = 3'd4;
            // Nothing ahead? Scan downward (highest numbered floor below)
            else if (behind[3]) next_floor = 3'd3;
            else if (behind[2]) next_floor = 3'd2;
            else if (behind[1]) next_floor = 3'd1;
            else if (behind[0]) next_floor = 3'd0;
        end else begin
            // Scan downward first (highest numbered floor below current)
            if      (ahead[3]) next_floor = 3'd3;
            if      (ahead[2]) next_floor = 3'd2;
            if      (ahead[1]) next_floor = 3'd1;
            if      (ahead[0]) next_floor = 3'd0;
            // Nothing ahead? Scan upward (lowest numbered floor above)
            else if (behind[1]) next_floor = 3'd1;
            else if (behind[2]) next_floor = 3'd2;
            else if (behind[3]) next_floor = 3'd3;
            else if (behind[4]) next_floor = 3'd4;
        end
    end

endmodule