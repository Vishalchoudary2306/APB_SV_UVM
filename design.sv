// Code your design here
// 32-bit AMBA APB RAM Controller Design
// FSM-based implementation with 4 states: IDLE, SETUP, ACCESS, TRANSFER

module apb_ram (
  input presetn,
  input pclk,
  input psel,
  input penable,
  input pwrite,
  input [31:0] paddr, pwdata,
  output reg [31:0] prdata,
  output reg pready, pslverr
);
  
  reg [31:0] mem [32];  // 32-bit wide memory with depth 32
  
  typedef enum {idle = 0, setup = 1, access = 2, transfer = 3} state_type;
 
  state_type state = idle; 
  
  always@(posedge pclk)
    begin
      if(presetn == 1'b0) //active low reset
        begin
        state <= idle;
        prdata <= 32'h00000000;
        pready <= 1'b0;
        pslverr <= 1'b0;
        
        // Initialize memory to zero on reset
        for(int i = 0; i < 32; i++) 
        begin
          mem[i] <= 0;
        end
        
       end 
      else 
        begin
    
      case(state)
      idle : 
      begin
        prdata <= 32'h00000000;
        pready <= 1'b0;
        pslverr <= 1'b0;
        if(psel == 1'b1)  // Only transition to setup when psel is asserted
          state <= setup;
        else
          state <= idle;
      end
      
      setup: // APB SETUP phase - first cycle of transaction
      begin
        prdata <= 32'h00000000;
        pready <= 1'b0;
        pslverr <= 1'b0;
        
        if(psel == 1'b1 && penable == 1'b1)  // ACCESS phase
          state <= access;
        else if(psel == 1'b0)  // Transaction aborted
          state <= idle;
        else
          state <= setup;  // Stay in setup if psel=1 but penable=0
      end
        
      access: // APB ACCESS phase - second cycle where operation occurs
      begin 
        if(psel == 1'b1 && penable == 1'b1)  // Proper APB ACCESS phase check
        begin
          if(pwrite) // Write operation
            begin
              if(paddr < 32) 
              begin
              mem[paddr] <= pwdata;
              state <= transfer;
              pslverr <= 1'b0;
              pready  <= 1'b1;
              prdata <= 32'h00000000;  // Clear prdata for write
              end
              else 
              begin
              state <= transfer;
              pready <= 1'b1;
              pslverr <= 1'b1;  // Error for invalid address
              prdata <= 32'h00000000;
              end
            end
          else  // Read operation
              begin
              if(paddr < 32) 
              begin
              prdata <= mem[paddr];
              state <= transfer;
              pready <= 1'b1;
              pslverr <= 1'b0;
              end
              else 
              begin
              state <= transfer;
              pready <= 1'b1;
              pslverr <= 1'b1;  // Error for invalid address
              prdata <= 32'h00000000;  // Return 0 for invalid address
              end
            end
        end
        else
           state <= idle;  // Go back to idle if APB signals are not valid
       end  
        
        transfer: // TRANSFER phase - transaction completion
        begin
          if(psel == 1'b0)  // Only transition when psel is deasserted
          begin
            state <= idle;
            pready <= 1'b0;
            pslverr <= 1'b0;
            prdata <= 32'h00000000;
          end
          else
          begin
            state <= setup;  // Go to setup for next transaction
            pready <= 1'b0;
            pslverr <= 1'b0;
          end
        end
        
      default : state <= idle;
   
      endcase
      
    end
  end
  
endmodule