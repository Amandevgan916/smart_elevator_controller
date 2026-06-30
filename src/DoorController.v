module DoorController #(
    parameter DOOR_OPEN_CYCLES = 8
)(
    input  wire clk,
    input  wire rst,
    input  wire door_cmd_open,
    input  wire door_obstruct,
    input  wire emergency,
    output reg  door_open,
    output reg  door_opening,
    output reg  door_closing,
    output reg  door_seq_done
);

    localparam S_CLOSED  = 2'd0;
    localparam S_OPENING = 2'd1;
    localparam S_OPEN    = 2'd2;
    localparam S_CLOSING = 2'd3;

    reg [1:0]  door_state;
    reg [1:0]  door_next;
    reg [3:0]  hold_timer;

    always @(posedge clk or posedge rst) begin
        if (rst || emergency) begin
            door_state <= S_CLOSED;
            hold_timer <= 4'd0;
        end else begin
            door_state <= door_next;

            if (door_state == S_OPENING && door_next == S_OPEN)
                hold_timer <= DOOR_OPEN_CYCLES - 1;
            else if (door_state == S_OPEN) begin
                if (door_obstruct)
                    hold_timer <= DOOR_OPEN_CYCLES - 1;
                else if (hold_timer != 4'd0)
                    hold_timer <= hold_timer - 1'd1;
            end
        end
    end

    always @(*) begin
        door_next = door_state;
        case (door_state)
            S_CLOSED:  if (door_cmd_open)    door_next = S_OPENING;
            S_OPENING:                        door_next = S_OPEN;
            S_OPEN:    if (hold_timer == 4'd0 && !door_obstruct)
                                              door_next = S_CLOSING;
            S_CLOSING:                        door_next = S_CLOSED;
            default:                          door_next = S_CLOSED;
        endcase
    end

    always @(*) begin
        door_open     = (door_state == S_OPEN || door_state == S_OPENING);
        door_opening  = (door_state == S_OPENING);
        door_closing  = (door_state == S_CLOSING);
        door_seq_done = (door_state == S_CLOSING);
    end

endmodule