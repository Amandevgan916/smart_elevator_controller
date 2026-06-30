module RequestManager (
    input  wire        clk,
    input  wire        rst,
    input  wire [4:0]  floor_req,
    input  wire [3:0]  call_up,
    input  wire [3:0]  call_dn,
    input  wire [2:0]  current_floor,
    input  wire        dir_up,
    input  wire        floor_reached,
    input  wire        emergency,
    output reg  [2:0]  next_floor,
    output reg         req_pending,
    output reg         req_at_current
);

    reg [4:0] req_active;

    always @(posedge clk or posedge rst) begin
        if (rst || emergency) begin
            req_active <= 5'b0;
        end else begin
            req_active[0] <= req_active[0] | floor_req[0] | call_up[0];
            req_active[1] <= req_active[1] | floor_req[1] | call_up[1] | call_dn[0];
            req_active[2] <= req_active[2] | floor_req[2] | call_up[2] | call_dn[1];
            req_active[3] <= req_active[3] | floor_req[3] | call_up[3] | call_dn[2];
            req_active[4] <= req_active[4] | floor_req[4]              | call_dn[3];

            if (floor_reached)
                req_active[current_floor] <= 1'b0;
        end
    end

    always @(*) begin
        req_at_current = req_active[current_floor];
    end

    always @(*) begin
        req_pending = |req_active;
    end

    reg [4:0] ahead;
    reg [4:0] behind;
    integer i;

    always @(*) begin
        ahead  = 5'b0;
        behind = 5'b0;

        if (dir_up) begin
            for (i = 0; i < 5; i = i + 1) begin
                if (i > current_floor) ahead[i]  = req_active[i];
                if (i < current_floor) behind[i] = req_active[i];
            end
        end else begin
            for (i = 0; i < 5; i = i + 1) begin
                if (i < current_floor) ahead[i]  = req_active[i];
                if (i > current_floor) behind[i] = req_active[i];
            end
        end
    end

    always @(*) begin
        next_floor = current_floor;

        if (dir_up) begin
            if      (ahead[1]) next_floor = 3'd1;
            if      (ahead[2]) next_floor = 3'd2;
            if      (ahead[3]) next_floor = 3'd3;
            if      (ahead[4]) next_floor = 3'd4;
            else if (behind[3]) next_floor = 3'd3;
            else if (behind[2]) next_floor = 3'd2;
            else if (behind[1]) next_floor = 3'd1;
            else if (behind[0]) next_floor = 3'd0;
        end else begin
            if      (ahead[3]) next_floor = 3'd3;
            if      (ahead[2]) next_floor = 3'd2;
            if      (ahead[1]) next_floor = 3'd1;
            if      (ahead[0]) next_floor = 3'd0;
            else if (behind[1]) next_floor = 3'd1;
            else if (behind[2]) next_floor = 3'd2;
            else if (behind[3]) next_floor = 3'd3;
            else if (behind[4]) next_floor = 3'd4;
        end
    end

endmodule