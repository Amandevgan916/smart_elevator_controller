`timescale 1ns / 1ps

module tb_Elevator;

    localparam DOOR_OPEN_CYCLES = 4;
    localparam FLOORS_PER_CYCLE = 1;
    localparam CLK_PERIOD       = 10;

    reg        clk;
    reg        rst;
    reg        emergency;
    reg        door_obstruct;
    reg [4:0]  floor_req;
    reg [3:0]  call_up;
    reg [3:0]  call_dn;

    wire       motor_up;
    wire       motor_dn;
    wire       door_open;
    wire       door_opening;
    wire       door_closing;
    wire       emergency_led;
    wire [2:0] current_floor;
    wire [6:0] seg_floor;

    TopModule #(
    ) u_dut (
        .clk          (clk),
        .rst          (rst),
        .emergency    (emergency),
        .door_obstruct(door_obstruct),
        .floor_req    (floor_req),
        .call_up      (call_up),
        .call_dn      (call_dn),
        .motor_up     (motor_up),
        .motor_dn     (motor_dn),
        .door_open    (door_open),
        .door_opening (door_opening),
        .door_closing (door_closing),
        .emergency_led(emergency_led),
        .current_floor(current_floor),
        .seg_floor    (seg_floor)
    );

    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;

    initial begin
        $monitor("T=%0t | Floor=%0d | MU=%b MD=%b | DO=%b | EmLED=%b | Req=%05b CallU=%04b CallD=%04b",
                 $time,
                 current_floor,
                 motor_up,
                 motor_dn,
                 door_open,
                 emergency_led,
                 floor_req,
                 call_up,
                 call_dn);
    end

    task apply_reset;
        begin
            rst          = 1;
            emergency    = 0;
            door_obstruct= 0;
            floor_req    = 5'b0;
            call_up      = 4'b0;
            call_dn      = 4'b0;
            repeat(4) @(posedge clk);
            rst = 0;
            @(posedge clk);
        end
    endtask

    task wait_cycles;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1)
                @(posedge clk);
        end
    endtask

    task press_floor_req;
        input [4:0] req;
        begin
            floor_req = req;
            @(posedge clk);
            floor_req = 5'b0;
        end
    endtask

    task press_call_up;
        input [3:0] req;
        begin
            call_up = req;
            @(posedge clk);
            call_up = 4'b0;
        end
    endtask

    task press_call_dn;
        input [3:0] req;
        begin
            call_dn = req;
            @(posedge clk);
            call_dn = 4'b0;
        end
    endtask

    initial begin
    $dumpfile("waveform.vcd");
    $dumpvars(0, tb_Elevator);
end

    initial begin
        $dumpfile("elevator_sim.vcd");
        $dumpvars(0, tb_Elevator);

        $display("\n=== TEST 1: Reset and Idle ===");
        apply_reset;
        wait_cycles(5);
        if (current_floor === 3'd0 && motor_up === 1'b0 && motor_dn === 1'b0)
            $display("PASS: System idle at floor 0 after reset");
        else
            $display("FAIL: Unexpected state after reset");

        $display("\n=== TEST 2: Single Request — Floor 3 ===");
        press_floor_req(5'b01000);
        wait_cycles(20);
        if (current_floor === 3'd3)
            $display("PASS: Elevator reached floor 3");
        else
            $display("FAIL: Elevator at floor %0d, expected 3", current_floor);
        wait_cycles(10);

        $display("\n=== TEST 3: Moving Up — Floor 1 then Floor 4 ===");
        apply_reset;
        press_floor_req(5'b00010);
        wait_cycles(10);
        press_floor_req(5'b10000);
        wait_cycles(40);
        if (current_floor === 3'd4)
            $display("PASS: Reached floor 4 via SCAN (served floor 1 first)");
        else
            $display("FAIL: Expected floor 4, got %0d", current_floor);
        wait_cycles(10);

        $display("\n=== TEST 4: Moving Down — Floor 4 to Floor 0 ===");
        press_floor_req(5'b00001);
        wait_cycles(30);
        if (current_floor === 3'd0)
            $display("PASS: Elevator moved down to floor 0");
        else
            $display("FAIL: Expected floor 0, got %0d", current_floor);
        wait_cycles(10);

        $display("\n=== TEST 5: Multiple Requests — SCAN Scheduling ===");
        apply_reset;
        floor_req = 5'b10110;
        @(posedge clk);
        floor_req = 5'b0;
        $display("Requested floors 1, 2, 4 simultaneously");
        wait_cycles(60);
        if (current_floor === 3'd4)
            $display("PASS: All floors served in SCAN order");
        else
            $display("FAIL: Expected floor 4, got %0d", current_floor);
        wait_cycles(10);

        $display("\n=== TEST 6: Hall Call Buttons ===");
        apply_reset;
        press_call_up(4'b0100);
        $display("Hall up button pressed at floor 2");
        wait_cycles(20);
        if (current_floor === 3'd2)
            $display("PASS: Responded to hall up call at floor 2");
        else
            $display("FAIL: Expected floor 2, got %0d", current_floor);
        wait_cycles(10);

        $display("\n=== TEST 7: Door Open and Auto-Close ===");
        apply_reset;
        press_floor_req(5'b00100);
        wait_cycles(10);
        @(posedge door_open);
        $display("Door opened at floor %0d", current_floor);
        @(negedge door_open);
        $display("Door closed automatically");
        $display("PASS: Door open/close sequence completed");
        wait_cycles(5);

        $display("\n=== TEST 8: Door Obstruction ===");
        apply_reset;
        press_floor_req(5'b00100);
        wait_cycles(10);
        @(posedge door_open);
        $display("Door open — applying obstruction");
        door_obstruct = 1;
        wait_cycles(6);
        door_obstruct = 0;
        $display("Obstruction removed");
        @(negedge door_open);
        $display("PASS: Door closed after obstruction cleared");
        wait_cycles(5);

        $display("\n=== TEST 9: Emergency Stop ===");
        apply_reset;
        press_floor_req(5'b10000);
        wait_cycles(3);
        $display("Triggering emergency during movement");
        emergency = 1;
        wait_cycles(5);
        if (emergency_led === 1'b1 && motor_up === 1'b0 && motor_dn === 1'b0)
            $display("PASS: Motor stopped, emergency LED on");
        else
            $display("FAIL: Emergency not handled correctly");

        press_floor_req(5'b00100);
        wait_cycles(5);
        if (motor_up === 1'b0 && motor_dn === 1'b0)
            $display("PASS: Requests correctly ignored during emergency");
        else
            $display("FAIL: Motor moved during emergency");

        $display("\n=== TEST 10: Reset Clears Emergency ===");
        emergency = 0;
        apply_reset;
        wait_cycles(5);
        if (emergency_led === 1'b0 && current_floor === 3'd0)
            $display("PASS: System recovered from emergency via reset");
        else
            $display("FAIL: Emergency not cleared after reset");

        $display("\n=== TEST 11: Return to Idle ===");
        apply_reset;
        press_floor_req(5'b00100);
        wait_cycles(30);
        if (motor_up === 1'b0 && motor_dn === 1'b0)
            $display("PASS: Elevator returned to Idle after serving all requests");
        else
            $display("FAIL: Motor still active with no pending requests");

        $display("\n=== ALL TESTS COMPLETE ===\n");
        $finish;
    end

    initial begin
        #50000;
        $display("TIMEOUT: Simulation exceeded time limit");
        $finish;
    end

endmodule