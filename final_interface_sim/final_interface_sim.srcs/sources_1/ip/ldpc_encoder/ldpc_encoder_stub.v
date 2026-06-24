// Copyright 1986-2018 Xilinx, Inc. All Rights Reserved.
// --------------------------------------------------------------------------------
// Tool Version: Vivado v.2018.3 (win64) Build 2405991 Thu Dec  6 23:38:27 MST 2018
// Date        : Tue Jun 23 22:26:42 2026
// Host        : HughesROG running 64-bit major release  (build 9200)
// Command     : write_verilog -force -mode synth_stub
//               D:/Xi_Proj/ZH_exp/FinalProject/final_interface_sim/final_interface_sim.srcs/sources_1/ip/ldpc_encoder/ldpc_encoder_stub.v
// Design      : ldpc_encoder
// Purpose     : Stub declaration of top-level module interface
// Device      : xczu5eg-sfvc784-2-e
// --------------------------------------------------------------------------------

// This empty module with port declaration file causes synthesis tools to infer a black box for IP.
// The synthesis directives are for Synopsys Synplify support to prevent IO buffer insertion.
// Please paste the declaration into a Verilog source file or add the file as an additional source.
(* X_CORE_INFO = "ldpc_v2_0_2,Vivado 2018.3" *)
module ldpc_encoder(reset_n, core_clk, s_axis_ctrl_tready, 
  s_axis_ctrl_tvalid, s_axis_ctrl_tdata, s_axis_din_tready, s_axis_din_tvalid, 
  s_axis_din_tlast, s_axis_din_tdata, m_axis_status_tready, m_axis_status_tvalid, 
  m_axis_status_tdata, m_axis_dout_tready, m_axis_dout_tvalid, m_axis_dout_tlast, 
  m_axis_dout_tdata)
/* synthesis syn_black_box black_box_pad_pin="reset_n,core_clk,s_axis_ctrl_tready,s_axis_ctrl_tvalid,s_axis_ctrl_tdata[31:0],s_axis_din_tready,s_axis_din_tvalid,s_axis_din_tlast,s_axis_din_tdata[127:0],m_axis_status_tready,m_axis_status_tvalid,m_axis_status_tdata[31:0],m_axis_dout_tready,m_axis_dout_tvalid,m_axis_dout_tlast,m_axis_dout_tdata[127:0]" */;
  input reset_n;
  input core_clk;
  output s_axis_ctrl_tready;
  input s_axis_ctrl_tvalid;
  input [31:0]s_axis_ctrl_tdata;
  output s_axis_din_tready;
  input s_axis_din_tvalid;
  input s_axis_din_tlast;
  input [127:0]s_axis_din_tdata;
  input m_axis_status_tready;
  output m_axis_status_tvalid;
  output [31:0]m_axis_status_tdata;
  input m_axis_dout_tready;
  output m_axis_dout_tvalid;
  output m_axis_dout_tlast;
  output [127:0]m_axis_dout_tdata;
endmodule
