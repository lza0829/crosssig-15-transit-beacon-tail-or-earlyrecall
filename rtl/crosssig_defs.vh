`ifndef CROSSSIG_DEFS_VH
`define CROSSSIG_DEFS_VH

// 四向主环相位编码
`define PH_NS_STRAIGHT  2'd0
`define PH_NS_LEFT      2'd1
`define PH_EW_STRAIGHT  2'd2
`define PH_EW_LEFT      2'd3

// 相位内部三段子状态
`define STG_GREEN       2'd0
`define STG_YELLOW      2'd1
`define STG_ALLRED      2'd2

// 车灯逻辑模式编码
`define LM_RED          3'd0
`define LM_GREEN        3'd1
`define LM_YELLOW       3'd2
`define LM_YFLASH       3'd3
`define LM_RFLASH       3'd4

// 行人过街灯逻辑模式编码
`define PED_DONT_WALK   2'd0
`define PED_WALK        2'd1
`define PED_FLASH       2'd2

// 特种抢占内部状态编码
`define PRM_IDLE        3'd0
`define PRM_HOLD_MIN    3'd1
`define PRM_CLEAR_YEL   3'd2
`define PRM_CLEAR_RED   3'd3
`define PRM_ACTIVE_GRN  3'd4
`define PRM_EXIT_YEL    3'd5
`define PRM_EXIT_RED    3'd6

// 默认路口时间常数（单位：路口秒拍）
`define DEF_MAIN_MIN_GREEN   8'd6
`define DEF_MAIN_BASE_GREEN  8'd8
`define DEF_MAIN_MAX_GREEN   8'd14
`define DEF_LEFT_MIN_GREEN   8'd4
`define DEF_LEFT_BASE_GREEN  8'd5
`define DEF_LEFT_MAX_GREEN   8'd9
`define DEF_EXT_STEP_SEC     8'd3
`define DEF_YELLOW_SEC       8'd3
`define DEF_ALLRED_SEC       8'd2
`define DEF_PED_WALK_SEC     8'd4
`define DEF_PED_FLASH_SEC    8'd3

`endif
