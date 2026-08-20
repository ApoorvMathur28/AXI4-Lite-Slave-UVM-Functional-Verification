// axi_sequence.sv
`include "uvm_macros.svh"
import uvm_pkg::*;

class axi_basic_sequence extends uvm_sequence #(axi_transaction);
    `uvm_object_utils(axi_basic_sequence)

    function new(string name = "axi_basic_sequence");
        super.new(name);
    endfunction

    task body();
        repeat (30) begin
            axi_transaction tr;
            tr = axi_transaction::type_id::create("tr");
            start_item(tr);
            assert(tr.randomize());
            finish_item(tr);
        end
    endtask

endclass