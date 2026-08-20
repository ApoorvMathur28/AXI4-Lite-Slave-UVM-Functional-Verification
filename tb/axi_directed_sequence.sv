// axi_directed_sequence.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_directed_sequence extends uvm_sequence #(axi_transaction);
    `uvm_object_utils(axi_directed_sequence)

    function new(string name = "axi_directed_sequence");
        super.new(name);
    endfunction

    task body();
        write_reg(8'h00, 32'h1111_1111);
        write_reg(8'h04, 32'h2222_2222);
        write_reg(8'h08, 32'h3333_3333);
        write_reg(8'h0C, 32'h4444_4444);
    endtask

    task write_reg(bit [7:0] addr, bit [31:0] data);
        axi_transaction tr;
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.addr     = addr;
        tr.data     = data;
        tr.is_write = 1;
        finish_item(tr);
    endtask

endclass