// axi_driver.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_driver extends uvm_driver #(axi_transaction);
    `uvm_component_utils(axi_driver)

    virtual axi_if vif;   // handle to the real interface, set from outside

    function new(string name = "axi_driver", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db#(virtual axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "virtual interface not set for driver")
    endfunction

    task run_phase(uvm_phase phase);
        forever begin
            axi_transaction tr;
            seq_item_port.get_next_item(tr);
            drive_transaction(tr);
            seq_item_port.item_done();
        end
    endtask

    task drive_transaction(axi_transaction tr);
        @(posedge vif.ACLK);
        if (tr.is_write) begin
            vif.AWADDR  <= tr.addr;
            vif.AWVALID <= 1'b1;
            vif.WDATA   <= tr.data;
            vif.WSTRB   <= 4'hF;
            vif.WVALID  <= 1'b1;
            vif.BREADY  <= 1'b1;

            @(posedge vif.ACLK);
            while (!(vif.AWREADY && vif.WREADY)) @(posedge vif.ACLK);
            vif.AWVALID <= 1'b0;
            vif.WVALID  <= 1'b0;

            while (!vif.BVALID) @(posedge vif.ACLK);
            tr.resp = vif.BRESP;
            @(posedge vif.ACLK);
            vif.BREADY <= 1'b0;
        end else begin
            vif.ARADDR  <= tr.addr;
            vif.ARVALID <= 1'b1;
            vif.RREADY  <= 1'b1;

            @(posedge vif.ACLK);
            while (!vif.ARREADY) @(posedge vif.ACLK);
            vif.ARVALID <= 1'b0;

            while (!vif.RVALID) @(posedge vif.ACLK);
            tr.data = vif.RDATA;
            tr.resp = vif.RRESP;
            @(posedge vif.ACLK);
            vif.RREADY <= 1'b0;
        end
    endtask

endclass