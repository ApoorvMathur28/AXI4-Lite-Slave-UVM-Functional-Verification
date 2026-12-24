// Plain (non-UVM) self-checking testbench for axi4lite_slave.
// Runs in Icarus Verilog, which cannot run the UVM testbench in ../tb.
//   vvp sim           normal tests
//   vvp sim +stall    also tests a master that is slow to take read data
`timescale 1ns/1ps
module axi_slave_tb;
    logic        ACLK = 0, ARESETN = 0;
    logic [7:0]  AWADDR = 0, ARADDR = 0;
    logic        AWVALID = 0, WVALID = 0, BREADY = 0, ARVALID = 0, RREADY = 0;
    logic [31:0] WDATA = 0;
    logic [3:0]  WSTRB = 0;
    wire         AWREADY, WREADY, BVALID, ARREADY, RVALID;
    wire  [1:0]  BRESP, RRESP;
    wire  [31:0] RDATA;

    axi4lite_slave dut (.*);

    always #5 ACLK = ~ACLK;                 // 10 ns clock

    integer errors = 0, checks = 0;
    logic [31:0] got;
    logic [1:0]  resp;

    task automatic check(input string what, input [31:0] actual, input [31:0] want);
        checks++;
        if (actual !== want) begin
            errors++;
            $display("FAIL  %s: got %h, expected %h", what, actual, want);
        end else
            $display("ok    %s = %h", what, actual);
    endtask

    // Inputs change on the falling edge, so they are stable at the rising edge.
    task automatic write(input [7:0] addr, input [31:0] data, input [3:0] strb);
        @(negedge ACLK);
        AWADDR = addr; WDATA = data; WSTRB = strb;
        AWVALID = 1; WVALID = 1; BREADY = 1;
        do @(posedge ACLK); while (!(AWREADY && WREADY));
        @(negedge ACLK); AWVALID = 0; WVALID = 0;
        while (!BVALID) @(negedge ACLK);
        resp = BRESP;
        @(negedge ACLK); BREADY = 0;
    endtask

    task automatic send_read_addr(input [7:0] addr);
        integer n;
        @(negedge ACLK);
        ARADDR = addr; ARVALID = 1; n = 0;
        do begin @(posedge ACLK); n++; end while (!ARREADY && n < 50);
        @(negedge ACLK); ARVALID = 0;
    endtask

    task automatic take_read_data;
        integer n;
        n = 0;
        RREADY = 1;
        while (!RVALID && n < 20) begin @(negedge ACLK); n++; end
        if (RVALID) begin got = RDATA; resp = RRESP; end
        else        begin got = 'x;    resp = 'x; $display("      no read data arrived"); end
        @(negedge ACLK); RREADY = 0;
    endtask

    task automatic read(input [7:0] addr);
        send_read_addr(addr);
        take_read_data();
    endtask

    initial begin
        $dumpfile("axi.vcd");
        $dumpvars(0, axi_slave_tb);
        repeat (4) @(negedge ACLK);
        ARESETN = 1;

        $display("-- write then read all four registers");
        write(8'h00, 32'h11111111, 4'hF);
        write(8'h04, 32'h22222222, 4'hF);
        write(8'h08, 32'h33333333, 4'hF);
        write(8'h0C, 32'hCAFEF00D, 4'hF);
        read(8'h00); check("reg0", got, 32'h11111111);
        read(8'h04); check("reg1", got, 32'h22222222);
        read(8'h08); check("reg2", got, 32'h33333333);
        read(8'h0C); check("reg3", got, 32'hCAFEF00D);

        $display("-- write only one byte (WSTRB)");
        write(8'h00, 32'hAABBCCDD, 4'b0010);
        read(8'h00); check("reg0 after byte write", got, 32'h1111CC11);

        $display("-- addresses that do not exist must give SLVERR (2)");
        write(8'h10, 32'hDEADBEEF, 4'hF); check("BRESP", resp, 2);
        read(8'h10);                      check("RRESP", resp, 2);
        read(8'h00); check("reg0 unchanged", got, 32'h1111CC11);

        if ($test$plusargs("stall")) begin
            $display("-- second read sent while the first is still waiting (RREADY low)");
            fork
                begin send_read_addr(8'h04); send_read_addr(8'h08); end
                begin repeat (12) @(negedge ACLK);
                      take_read_data(); check("first read (reg1)", got, 32'h22222222);
                      take_read_data(); check("second read (reg2)", got, 32'h33333333); end
            join
        end

        if (errors == 0) $display("PASS: all %0d checks OK", checks);
        else             $display("FAILED: %0d of %0d checks", errors, checks);
        $finish;
    end
endmodule
