# Copyright (C) 2022, Xilinx, Inc.
# Copyright (C) 2022, Advanced Micro Devices, Inc.
# SPDX-License-Identifier: Apache-2.0

# JB MCP9808 IIC Signals
# JB pin 1 (A0) -> Not connected
# JB pin 2 (Alert) -> Not connected
# JB pin 3 (SDA)
set_property -dict { PACKAGE_PIN U7   IOSTANDARD LVCMOS33 } [get_ports { iic_sda_io }];
# JB pin 4 (SCL)
set_property -dict { PACKAGE_PIN V7   IOSTANDARD LVCMOS33 } [get_ports { iic_scl_io }];

# LD0-LD2 on AXI GPIO (LD3 is driven by blinky)
set_property -dict { PACKAGE_PIN M14  IOSTANDARD LVCMOS33 } [get_ports { leds_3bits_tri_o[0] }];
set_property -dict { PACKAGE_PIN M15  IOSTANDARD LVCMOS33 } [get_ports { leds_3bits_tri_o[1] }];
set_property -dict { PACKAGE_PIN G14  IOSTANDARD LVCMOS33 } [get_ports { leds_3bits_tri_o[2] }];

# LD3 driven by blinky
set_property -dict { PACKAGE_PIN D18  IOSTANDARD LVCMOS33 } [get_ports { led_blink }];
