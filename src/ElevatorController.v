module ElevatorController #(
    parameter DOOR_OPEN_CYCLES = 8,
    parameter FLOORS_PER_CYCLE = 1,
    parameter NUM_FLOORS       = 5
)(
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
    output wire [2:0] current_floor
);

    wire sm_move_up;
    wire sm_move_dn;
    wire sm_motor_inhibit;
    wire sm_door_cmd_open;
    wire sm_dir_up;
    wire mc_floor_reached;
    wire rm_req_pending;
    wire rm_req_at_current;
    wire [2:0] rm_next_floor;
    wire dc_door_seq_done;

    RequestManager u_req_mgr (
        .clk            (clk),
        .rst            (rst),
        .floor_req      (floor_req),
        .call_up        (call_up),
        .call_dn        (call_dn),
        .current_floor  (current_floor),
        .dir_up         (sm_dir_up),
        .floor_reached  (mc_floor_reached),
        .emergency      (emergency),
        .next_floor     (rm_next_floor),
        .req_pending    (rm_req_pending),
        .req_at_current (rm_req_at_current)
    );

    DoorController #(
        .DOOR_OPEN_CYCLES (DOOR_OPEN_CYCLES)
    ) u_door_ctrl (
        .clk          (clk),
        .rst          (rst),
        .door_cmd_open(sm_door_cmd_open),
        .door_obstruct(door_obstruct),
        .emergency    (emergency),
        .door_open    (door_open),
        .door_opening (door_opening),
        .door_closing (door_closing),
        .door_seq_done(dc_door_seq_done)
    );

    MotorController #(
        .NUM_FLOORS       (NUM_FLOORS),
        .FLOORS_PER_CYCLE (FLOORS_PER_CYCLE)
    ) u_motor_ctrl (
        .clk           (clk),
        .rst           (rst),
        .move_up       (sm_move_up),
        .move_dn       (sm_move_dn),
        .motor_inhibit (sm_motor_inhibit),
        .target_floor  (rm_next_floor),
        .current_floor (current_floor),
        .motor_up      (motor_up),
        .motor_dn      (motor_dn),
        .floor_reached (mc_floor_reached)
    );

    StateMachine u_fsm (
        .clk            (clk),
        .rst            (rst),
        .emergency      (emergency),
        .req_pending    (rm_req_pending),
        .req_at_current (rm_req_at_current),
        .floor_reached  (mc_floor_reached),
        .door_seq_done  (dc_door_seq_done),
        .current_floor  (current_floor),
        .next_floor     (rm_next_floor),
        .move_up        (sm_move_up),
        .move_dn        (sm_move_dn),
        .motor_inhibit  (sm_motor_inhibit),
        .door_cmd_open  (sm_door_cmd_open),
        .dir_up         (sm_dir_up),
        .emergency_led  (emergency_led)
    );

endmodule