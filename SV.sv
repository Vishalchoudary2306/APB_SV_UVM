// Code your testbench here
// or browse Examples
// Combined APB UVM Testbench with Interface
// File: testbench.sv
// For EDA Playground - includes interface + complete UVM testbench

`timescale 1ns / 1ps

`include "uvm_macros.svh"
import uvm_pkg::*;

//=============================================================================
// APB Interface Definition
//=============================================================================
interface apb_if();
  
  // APB Clock and Reset
  logic        pclk;
  logic        presetn;
  
  // APB Control Signals
  logic        psel;      // Peripheral select
  logic        penable;   // Enable signal
  logic        pwrite;    // Write enable (1=write, 0=read)
  logic        pready;    // Ready signal from slave
  logic        pslverr;   // Slave error signal
  
  // APB Data Signals
  logic [31:0] paddr;     // Address bus
  logic [31:0] pwdata;    // Write data bus
  logic [31:0] prdata;    // Read data bus
  
endinterface : apb_if

//=============================================================================
// UVM Configuration Class
//=============================================================================
class apb_config extends uvm_object;
  `uvm_object_utils(apb_config)
  
  function new(string name = "apb_config");
    super.new(name);
  endfunction
  
  uvm_active_passive_enum is_active = UVM_ACTIVE;
 
endclass

//=============================================================================
// Operation Mode Enumeration
//=============================================================================
typedef enum bit [1:0] {readd = 0, writed = 1, rst = 2} oper_mode;

//=============================================================================
// Transaction Class
//=============================================================================
class transaction extends uvm_sequence_item;
  
  rand oper_mode   op;
  rand logic       PWRITE;
  rand logic [31:0] PWDATA;
  rand logic [31:0] PADDR;
  
  // Output Signals of DUT for APB transaction
  logic             PREADY;
  logic             PSLVERR;
  logic [31:0]      PRDATA;

  `uvm_object_utils_begin(transaction)
    `uvm_field_int (PWRITE,UVM_ALL_ON)
    `uvm_field_int (PWDATA,UVM_ALL_ON)
    `uvm_field_int (PADDR,UVM_ALL_ON)
    `uvm_field_int (PREADY,UVM_ALL_ON)
    `uvm_field_int (PSLVERR,UVM_ALL_ON)
    `uvm_field_int (PRDATA,UVM_ALL_ON)
    `uvm_field_enum(oper_mode, op, UVM_DEFAULT)
  `uvm_object_utils_end
  
  constraint addr_c { PADDR <= 31; }
  constraint addr_c_err { PADDR > 31; }
 
  function new(string name = "transaction");
    super.new(name);
  endfunction
 
endclass : transaction

//=============================================================================
// Functional Coverage Class - 100% Coverage Goals
//=============================================================================
class apb_coverage extends uvm_object;
  `uvm_object_utils(apb_coverage)
  
  // Coverage items
  bit [31:0] addr;
  bit [31:0] data;
  bit        write_op;
  bit        read_op;
  bit        error_op;
  bit        reset_op;
  
  // Coverage Groups
  covergroup apb_cg;
    
    // Address coverage - all valid addresses
    addr_cp: coverpoint addr {
      bins valid_addr_0_15[] = {[0:15]};
      bins valid_addr_16_31[] = {[16:31]};
      bins invalid_addr_32_35[] = {[32:35]};
      bins invalid_addr_100_150[] = {[100:150]};
      bins invalid_addr_1000_1050[] = {[1000:1050]};
      bins invalid_addr_max = {32'hFFFF_FFFF, 32'hFFFF_FFFE};
    }
    
    // Data patterns coverage
    data_cp: coverpoint data {
      bins zero = {32'h0000_0000};
      bins all_ones = {32'hFFFF_FFFF};
      bins pattern_5555 = {32'h5555_5555};
      bins pattern_AAAA = {32'hAAAA_AAAA};
      bins pattern_0F0F = {32'h0F0F_0F0F};
      bins pattern_F0F0 = {32'hF0F0_F0F0};
      bins random_low[] = {[1:255]};
      bins random_mid[] = {[256:65535]};
      bins random_high[] = {[65536:16777215]};
      bins very_high[] = {[16777216:33554431]};
    }
    
    // Operation type coverage
    operation_cp: coverpoint {write_op, read_op, error_op, reset_op} {
      bins write_only = {4'b1000};
      bins read_only = {4'b0100};
      bins error_only = {4'b0010};
      bins reset_only = {4'b0001};
    }
    
    // Address boundary coverage
    addr_boundary_cp: coverpoint addr {
      bins addr_0 = {0};
      bins addr_1 = {1};
      bins addr_30 = {30};
      bins addr_31 = {31};        // Last valid
      bins addr_32 = {32};        // First invalid
      bins addr_33 = {33};
      bins very_high[] = {[1000:2000]};
      bins max_addr = {32'hFFFF_FFFF};
    }
    
    // Write-Read sequences coverage
    write_read_sequence_cp: coverpoint {write_op, read_op} {
      bins write_only = {2'b10};
      bins read_only = {2'b01};
      bins write_read = {2'b11};
      bins neither = {2'b00};
    }
    
    // Cross coverage - Operation with Address
    addr_op_cross: cross addr_cp, operation_cp {
      bins valid_addr_write = binsof(addr_cp.valid_addr_0_15) && binsof(operation_cp.write_only);
      bins valid_addr_read = binsof(addr_cp.valid_addr_0_15) && binsof(operation_cp.read_only);
      bins invalid_addr_write = binsof(addr_cp.invalid_addr_32_35) && binsof(operation_cp.write_only);
      bins invalid_addr_read = binsof(addr_cp.invalid_addr_32_35) && binsof(operation_cp.read_only);
    }
    
    // Cross coverage - Data patterns with operations
    data_op_cross: cross data_cp, operation_cp {
      bins zero_write = binsof(data_cp.zero) && binsof(operation_cp.write_only);
      bins ones_write = binsof(data_cp.all_ones) && binsof(operation_cp.write_only);
      bins pattern_write = binsof(data_cp.pattern_5555) && binsof(operation_cp.write_only);
    }
    
  endgroup
  
  function new(string name = "apb_coverage");
    super.new(name);
    apb_cg = new();
  endfunction
  
  function void sample_coverage(transaction tr);
    addr = tr.PADDR;
    data = tr.PWDATA;
    write_op = (tr.op == writed);
    read_op = (tr.op == readd);
    error_op = tr.PSLVERR;
    reset_op = (tr.op == rst);
    apb_cg.sample();
  endfunction
  
  function void display_coverage();
    $display("=== Functional Coverage Report ===");
    $display("Total Coverage: %0.2f%%", apb_cg.get_coverage());
    $display("Address Coverage: %0.2f%%", apb_cg.addr_cp.get_coverage());
    $display("Data Coverage: %0.2f%%", apb_cg.data_cp.get_coverage());
    $display("Operation Coverage: %0.2f%%", apb_cg.operation_cp.get_coverage());
    $display("Address Boundary Coverage: %0.2f%%", apb_cg.addr_boundary_cp.get_coverage());
    $display("Cross Coverage (Addr-Op): %0.2f%%", apb_cg.addr_op_cross.get_coverage());
    $display("Cross Coverage (Data-Op): %0.2f%%", apb_cg.data_op_cross.get_coverage());
    $display("==================================");
  endfunction
  
endclass

//=============================================================================
// Enhanced Sequences for 100% Coverage
//=============================================================================

// All valid addresses sequence
class all_addr_write extends uvm_sequence#(transaction);
  `uvm_object_utils(all_addr_write)
  
  transaction tr;
  
  function new(string name = "all_addr_write");
    super.new(name);
  endfunction
  
  virtual task body();
    // Write to every valid address
    for(int i = 0; i < 32; i++) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(0);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      tr.op = writed;
      tr.PADDR = i;
      tr.PWDATA = $random();
      finish_item(tr);
    end
  endtask
endclass

// Data pattern sequence
class data_pattern_test extends uvm_sequence#(transaction);
  `uvm_object_utils(data_pattern_test)
  
  transaction tr;
  bit [31:0] patterns[] = {32'h0000_0000, 32'hFFFF_FFFF, 32'h5555_5555, 32'hAAAA_AAAA, 
                          32'h0F0F_0F0F, 32'hF0F0_F0F0, 32'h1234_5678, 32'hDEAD_BEEF};
  
  function new(string name = "data_pattern_test");
    super.new(name);
  endfunction
  
  virtual task body();
    foreach(patterns[i]) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize());
      tr.op = writed;
      tr.PWDATA = patterns[i];
      finish_item(tr);
      
      // Read back the same address
      start_item(tr);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

// Boundary address test
class boundary_addr_test extends uvm_sequence#(transaction);
  `uvm_object_utils(boundary_addr_test)
  
  transaction tr;
  bit [31:0] boundary_addrs[] = {0, 1, 30, 31, 32, 33, 100, 1000, 32'hFFFF_FFFF};
  
  function new(string name = "boundary_addr_test");
    super.new(name);
  endfunction
  
  virtual task body();
    foreach(boundary_addrs[i]) begin
      // Write test
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(0);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      tr.op = writed;
      tr.PADDR = boundary_addrs[i];
      tr.PWDATA = $random();
      finish_item(tr);
      
      // Read test
      start_item(tr);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

//=============================================================================
// UVM Sequences (Original)
//=============================================================================

// Write Data Sequence
class write_data extends uvm_sequence#(transaction);
  `uvm_object_utils(write_data)
  
  transaction tr;
 
  function new(string name = "write_data");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize);
      tr.op = writed;
      finish_item(tr);
    end
  endtask
endclass

// Read Data Sequence
class read_data extends uvm_sequence#(transaction);
  `uvm_object_utils(read_data)
  
  transaction tr;
 
  function new(string name = "read_data");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

// Write then Read Sequence
class write_read extends uvm_sequence#(transaction);
  `uvm_object_utils(write_read)
  
  transaction tr;
 
  function new(string name = "write_read");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      
      start_item(tr);
      assert(tr.randomize);
      tr.op = writed;
      finish_item(tr);
      
      start_item(tr);
      assert(tr.randomize);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

// Bulk Write then Bulk Read Sequence
class writeb_readb extends uvm_sequence#(transaction);
  `uvm_object_utils(writeb_readb)
  
  transaction tr;
 
  function new(string name = "writeb_readb");
    super.new(name);
  endfunction
  
  virtual task body();
    // Bulk write
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize);
      tr.op = writed;
      finish_item(tr);
    end
    
    // Bulk read
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

// Write Error Sequence
class write_err extends uvm_sequence#(transaction);
  `uvm_object_utils(write_err)
  
  transaction tr;
 
  function new(string name = "write_err");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(0);
      tr.addr_c_err.constraint_mode(1);
      start_item(tr);
      assert(tr.randomize);
      tr.op = writed;
      finish_item(tr);
    end
  endtask
endclass

// Read Error Sequence
class read_err extends uvm_sequence#(transaction);
  `uvm_object_utils(read_err)
  
  transaction tr;
 
  function new(string name = "read_err");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(0);
      tr.addr_c_err.constraint_mode(1);
      start_item(tr);
      assert(tr.randomize);
      tr.op = readd;
      finish_item(tr);
    end
  endtask
endclass

// Reset DUT Sequence
class reset_dut extends uvm_sequence#(transaction);
  `uvm_object_utils(reset_dut)
  
  transaction tr;
 
  function new(string name = "reset_dut");
    super.new(name);
  endfunction
  
  virtual task body();
    repeat(15) begin
      tr = transaction::type_id::create("tr");
      tr.addr_c.constraint_mode(1);
      tr.addr_c_err.constraint_mode(0);
      start_item(tr);
      assert(tr.randomize);
      tr.op = rst;
      finish_item(tr);
    end
  endtask
endclass

//=============================================================================
// Driver Class
//=============================================================================
class driver extends uvm_driver #(transaction);
  `uvm_component_utils(driver)
  
  virtual apb_if vif;
  transaction tr;
  
  function new(input string path = "drv", uvm_component parent = null);
    super.new(path,parent);
  endfunction
  
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tr = transaction::type_id::create("tr");
    if(!uvm_config_db#(virtual apb_if)::get(this,"","vif",vif))
      `uvm_error("drv","Unable to access Interface");
  endfunction
  
  task reset_dut();
    repeat(5) begin
      vif.presetn   <= 1'b0;
      vif.paddr     <= 'h0;
      vif.pwdata    <= 'h0;
      vif.pwrite    <= 'b0;
      vif.psel      <= 'b0;
      vif.penable   <= 'b0; 
      `uvm_info("DRV", "System Reset : Start of Simulation", UVM_MEDIUM);
      @(posedge vif.pclk);
    end
  endtask
  
  task drive();
    reset_dut();
    forever begin
      seq_item_port.get_next_item(tr);
      
      if(tr.op == rst) begin
        vif.presetn   <= 1'b0;
        vif.paddr     <= 'h0;
        vif.pwdata    <= 'h0;
        vif.pwrite    <= 'b0;
        vif.psel      <= 'b0;
        vif.penable   <= 'b0;
        @(posedge vif.pclk);  
      end
      else if(tr.op == writed) begin
        vif.psel    <= 1'b1;
        vif.paddr   <= tr.PADDR;
        vif.pwdata  <= tr.PWDATA;
        vif.presetn <= 1'b1;
        vif.pwrite  <= 1'b1;
        @(posedge vif.pclk);
        vif.penable <= 1'b1;
        `uvm_info("DRV", $sformatf("mode:%0s, addr:%0d, wdata:%0d",tr.op.name(),tr.PADDR,tr.PWDATA), UVM_NONE);
        @(posedge vif.pready);
        vif.psel    <= 1'b0;
        vif.penable <= 1'b0;
        tr.PSLVERR   = vif.pslverr;
      end
      else if(tr.op == readd) begin
        vif.psel    <= 1'b1;
        vif.paddr   <= tr.PADDR;
        vif.presetn <= 1'b1;
        vif.pwrite  <= 1'b0;
        @(posedge vif.pclk);
        vif.penable <= 1'b1;
        `uvm_info("DRV", $sformatf("mode:%0s, addr:%0d",tr.op.name(),tr.PADDR), UVM_NONE);
        @(posedge vif.pready);
        vif.psel    <= 1'b0;
        vif.penable <= 1'b0;
        tr.PRDATA   = vif.prdata;
        tr.PSLVERR  = vif.pslverr;
      end
      
      seq_item_port.item_done();
    end
  endtask
  
  virtual task run_phase(uvm_phase phase);
    drive();
  endtask
 
endclass

//=============================================================================
// Monitor Class
//=============================================================================
class mon extends uvm_monitor;
  `uvm_component_utils(mon)
 
  uvm_analysis_port#(transaction) send;
  transaction tr;
  virtual apb_if vif;
  apb_coverage cov;  // Coverage collector
 
  function new(input string inst = "mon", uvm_component parent = null);
    super.new(inst,parent);
  endfunction
    
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    tr = transaction::type_id::create("tr");
    send = new("send", this);
    cov = apb_coverage::type_id::create("cov");  // Create coverage object
    if(!uvm_config_db#(virtual apb_if)::get(this,"","vif",vif))
      `uvm_error("MON","Unable to access Interface");
  endfunction
    
  virtual task run_phase(uvm_phase phase);
    forever begin
      @(posedge vif.pclk);
      if(!vif.presetn) begin
        tr.op = rst; 
        `uvm_info("MON", "SYSTEM RESET DETECTED", UVM_NONE);
        cov.sample_coverage(tr);  // Sample coverage
        send.write(tr);
      end
      else if (vif.presetn && vif.psel && vif.penable && vif.pwrite) begin
        @(posedge vif.pready);
        tr.op     = writed;
        tr.PWDATA = vif.pwdata;
        tr.PADDR  = vif.paddr;
        tr.PSLVERR = vif.pslverr;
        `uvm_info("MON", $sformatf("DATA WRITE addr:%0d data:%0d slverr:%0d",tr.PADDR,tr.PWDATA,tr.PSLVERR), UVM_NONE); 
        cov.sample_coverage(tr);  // Sample coverage
        send.write(tr);
      end
      else if (vif.presetn && vif.psel && vif.penable && !vif.pwrite) begin
        @(posedge vif.pready);
        tr.op     = readd; 
        tr.PADDR  = vif.paddr;
        tr.PRDATA = vif.prdata;
        tr.PSLVERR = vif.pslverr;
        `uvm_info("MON", $sformatf("DATA READ addr:%0d data:%0d slverr:%0d",tr.PADDR, tr.PRDATA,tr.PSLVERR), UVM_NONE); 
        cov.sample_coverage(tr);  // Sample coverage
        send.write(tr);
      end
    end
  endtask
  
  virtual function void report_phase(uvm_phase phase);
    super.report_phase(phase);
    cov.display_coverage();  // Display final coverage report
  endfunction
 
endclass

//=============================================================================
// Scoreboard Class
//=============================================================================
class sco extends uvm_scoreboard;
  `uvm_component_utils(sco)
 
  uvm_analysis_imp#(transaction,sco) recv;
  bit [31:0] arr[32] = '{default:0};
  bit [31:0] addr = 0;
  bit [31:0] data_rd = 0;
 
  function new(input string inst = "sco", uvm_component parent = null);
    super.new(inst,parent);
  endfunction
    
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    recv = new("recv", this);
  endfunction
    
  virtual function void write(transaction tr);
    if(tr.op == rst) begin
      `uvm_info("SCO", "SYSTEM RESET DETECTED", UVM_NONE);
    end  
    else if (tr.op == writed) begin
      if(tr.PSLVERR == 1'b1) begin
        `uvm_info("SCO", "SLV ERROR during WRITE OP", UVM_NONE);
      end
      else begin
        arr[tr.PADDR] = tr.PWDATA;
        `uvm_info("SCO", $sformatf("DATA WRITE OP  addr:%0d, wdata:%0d arr_wr:%0d",tr.PADDR,tr.PWDATA, arr[tr.PADDR]), UVM_NONE);
      end
    end
    else if (tr.op == readd) begin
      if(tr.PSLVERR == 1'b1) begin
        `uvm_info("SCO", "SLV ERROR during READ OP", UVM_NONE);
      end
      else begin
        data_rd = arr[tr.PADDR];
        if (data_rd == tr.PRDATA)
          `uvm_info("SCO", $sformatf("DATA MATCHED : addr:%0d, rdata:%0d",tr.PADDR,tr.PRDATA), UVM_NONE)
        else
          `uvm_info("SCO",$sformatf("TEST FAILED : addr:%0d, rdata:%0d data_rd_arr:%0d",tr.PADDR,tr.PRDATA,data_rd), UVM_NONE) 
      end
    end
    $display("----------------------------------------------------------------");
  endfunction
 
endclass

//=============================================================================
// Agent Class
//=============================================================================
class agent extends uvm_agent;
  `uvm_component_utils(agent)
  
  apb_config cfg;
 
  function new(input string inst = "agent", uvm_component parent = null);
    super.new(inst,parent);
  endfunction
 
  driver d;
  uvm_sequencer#(transaction) seqr;
  mon m;
 
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = apb_config::type_id::create("cfg"); 
    m = mon::type_id::create("m",this);
  
    if(cfg.is_active == UVM_ACTIVE) begin   
      d = driver::type_id::create("d",this);
      seqr = uvm_sequencer#(transaction)::type_id::create("seqr", this);
    end
  endfunction
 
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(cfg.is_active == UVM_ACTIVE) begin  
      d.seq_item_port.connect(seqr.seq_item_export);
    end
  endfunction
 
endclass

//=============================================================================
// Environment Class
//=============================================================================
class env extends uvm_env;
  `uvm_component_utils(env)
 
  function new(input string inst = "env", uvm_component c);
    super.new(inst,c);
  endfunction
 
  agent a;
  sco s;
 
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    a = agent::type_id::create("a",this);
    s = sco::type_id::create("s", this);
  endfunction
 
  virtual function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    a.m.send.connect(s.recv);
  endfunction
 
endclass

//=============================================================================
// Test Class
//=============================================================================
class test extends uvm_test;
  `uvm_component_utils(test)
 
  function new(input string inst = "test", uvm_component c);
    super.new(inst,c);
  endfunction
 
  env e;
  
  // Original sequences
  write_read wrrd;
  writeb_readb wrrdb;
  write_data wdata;  
  read_data rdata;
  write_err werr;
  read_err rerr;
  reset_dut rstdut;
  
  // New coverage sequences
  all_addr_write all_addr_wr;
  data_pattern_test data_pat;
  boundary_addr_test boundary_test;
  
  virtual function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    e      = env::type_id::create("env",this);
    
    // Original sequences
    wrrd   = write_read::type_id::create("wrrd");
    wdata  = write_data::type_id::create("wdata");
    rdata  = read_data::type_id::create("rdata");
    wrrdb  = writeb_readb::type_id::create("wrrdb");
    werr   = write_err::type_id::create("werr");
    rerr   = read_err::type_id::create("rerr");
    rstdut = reset_dut::type_id::create("rstdut");
    
    // Coverage sequences
    all_addr_wr = all_addr_write::type_id::create("all_addr_wr");
    data_pat = data_pattern_test::type_id::create("data_pat");
    boundary_test = boundary_addr_test::type_id::create("boundary_test");
  endfunction
 
  virtual task run_phase(uvm_phase phase);
    phase.raise_objection(this);
    
    `uvm_info("TEST", "=== Starting Comprehensive Coverage Test ===", UVM_NONE);
    
    // Test 1: Reset functionality
    `uvm_info("TEST", "--- Test 1: Reset Test ---", UVM_NONE);
    rstdut.start(e.a.seqr);
    #50;
    
    // Test 2: All valid addresses
    `uvm_info("TEST", "--- Test 2: All Valid Addresses ---", UVM_NONE);
    all_addr_wr.start(e.a.seqr);
    #50;
    
    // Test 3: Data patterns
    `uvm_info("TEST", "--- Test 3: Data Patterns ---", UVM_NONE);
    data_pat.start(e.a.seqr);
    #50;
    
    // Test 4: Boundary addresses
    `uvm_info("TEST", "--- Test 4: Boundary Addresses ---", UVM_NONE);
    boundary_test.start(e.a.seqr);
    #50;
    
    // Test 5: Basic write/read
    `uvm_info("TEST", "--- Test 5: Basic Write/Read ---", UVM_NONE);
    wrrd.start(e.a.seqr);
    #50;
    
    // Test 6: Bulk operations
    `uvm_info("TEST", "--- Test 6: Bulk Operations ---", UVM_NONE);
    wrrdb.start(e.a.seqr);
    #50;
    
    // Test 7: Error conditions
    `uvm_info("TEST", "--- Test 7: Write Errors ---", UVM_NONE);
    werr.start(e.a.seqr);
    #50;
    
    `uvm_info("TEST", "--- Test 8: Read Errors ---", UVM_NONE);
    rerr.start(e.a.seqr);
    #50;
    
    // Test 9: Random operations for final coverage
    `uvm_info("TEST", "--- Test 9: Random Operations ---", UVM_NONE);
    wdata.start(e.a.seqr);
    rdata.start(e.a.seqr);
    #100;
    
    `uvm_info("TEST", "=== All Coverage Tests Completed ===", UVM_NONE);
    
    phase.drop_objection(this);
  endtask
endclass

//=============================================================================
// Testbench Module
//=============================================================================
module tb;
  
  apb_if vif();
  
  apb_ram dut (
    .presetn(vif.presetn), 
    .pclk(vif.pclk), 
    .psel(vif.psel), 
    .penable(vif.penable), 
    .pwrite(vif.pwrite), 
    .paddr(vif.paddr), 
    .pwdata(vif.pwdata), 
    .prdata(vif.prdata), 
    .pready(vif.pready), 
    .pslverr(vif.pslverr)
  );
  
  initial begin
    vif.pclk <= 0;
  end
 
  always #10 vif.pclk <= ~vif.pclk;
  
  initial begin
    uvm_config_db#(virtual apb_if)::set(null, "*", "vif", vif);
    run_test("test");
  end
  
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars;
  end
 
endmodule