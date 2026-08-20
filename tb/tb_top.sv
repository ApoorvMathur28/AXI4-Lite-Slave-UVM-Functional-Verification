// tb_top.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

module tb_top;

    logic ACLK;
    logic ARESETN;

    initial ACLK = 0;
    always #5 ACLK = ~ACLK;

    initial begin
        ARESETN = 0;
        repeat (4) @(posedge ACLK);
        ARESETN = 1;
    end

    axi_if vif(ACLK, ARESETN);

    axi4lite_slave dut (
        .ACLK(ACLK), .ARESETN(ARESETN),
        .AWADDR(vif.AWADDR), .AWVALID(vif.AWVALID), .AWREADY(vif.AWREADY),
        .WDATA(vif.WDATA), .WSTRB(vif.WSTRB), .WVALID(vif.WVALID), .WREADY(vif.WREADY),
        .BRESP(vif.BRESP), .BVALID(vif.BVALID), .BREADY(vif.BREADY),
        .ARADDR(vif.ARADDR), .ARVALID(vif.ARVALID), .ARREADY(vif.ARREADY),
        .RDATA(vif.RDATA), .RRESP(vif.RRESP), .RVALID(vif.RVALID), .RREADY(vif.RREADY)
    );

    initial begin
        uvm_config_db#(virtual axi_if)::set(null, "*", "vif", vif);
        run_test("axi_base_test");
    end

endmodule