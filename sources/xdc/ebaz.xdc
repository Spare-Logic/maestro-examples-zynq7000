# EBAZ4205 (XC7Z010-1CLG400C) pin assignments.
# From KeitetsuWorks/EBAZ4205 (MIT, Copyright (c) 2021 Keitetsu) and matthewtran.dev.

# 25 MHz clock to the IP101GA PHY (FCLK_CLK1). Boards without crystal Y3 need it.
set_property -dict { PACKAGE_PIN U18  IOSTANDARD LVCMOS33 } [get_ports { phy_clk }];

# IP101GA PHY: ENET0 over EMIO, 100 Mbit MII
set_property -dict { PACKAGE_PIN U15  IOSTANDARD LVCMOS33 } [get_ports { mii_tx_clk }];
set_property -dict { PACKAGE_PIN W19  IOSTANDARD LVCMOS33 } [get_ports { mii_tx_en[0] }];
set_property -dict { PACKAGE_PIN W18  IOSTANDARD LVCMOS33 } [get_ports { mii_txd[0] }];
set_property -dict { PACKAGE_PIN Y18  IOSTANDARD LVCMOS33 } [get_ports { mii_txd[1] }];
set_property -dict { PACKAGE_PIN V18  IOSTANDARD LVCMOS33 } [get_ports { mii_txd[2] }];
set_property -dict { PACKAGE_PIN Y19  IOSTANDARD LVCMOS33 } [get_ports { mii_txd[3] }];
set_property -dict { PACKAGE_PIN U14  IOSTANDARD LVCMOS33 } [get_ports { mii_rx_clk }];
set_property -dict { PACKAGE_PIN W16  IOSTANDARD LVCMOS33 } [get_ports { mii_rx_dv }];
set_property -dict { PACKAGE_PIN Y16  IOSTANDARD LVCMOS33 } [get_ports { mii_rxd[0] }];
set_property -dict { PACKAGE_PIN V16  IOSTANDARD LVCMOS33 } [get_ports { mii_rxd[1] }];
set_property -dict { PACKAGE_PIN V17  IOSTANDARD LVCMOS33 } [get_ports { mii_rxd[2] }];
set_property -dict { PACKAGE_PIN Y17  IOSTANDARD LVCMOS33 } [get_ports { mii_rxd[3] }];
set_property -dict { PACKAGE_PIN W15  IOSTANDARD LVCMOS33 } [get_ports { mdio_mdc }];
set_property -dict { PACKAGE_PIN Y14  IOSTANDARD LVCMOS33 } [get_ports { mdio_mdio_io }];

# Green LED (active low), driven by blinky
set_property -dict { PACKAGE_PIN W13  IOSTANDARD LVCMOS33 } [get_ports { led_blink }];
# Red LED (active low), on EMIO GPIO 0: the Linux heartbeat LED
set_property -dict { PACKAGE_PIN W14  IOSTANDARD LVCMOS33 } [get_ports { led_red_n[0] }];

# Accessory board keypad (axi_gpio_0 channel 1), active low: pressed reads 0.
# The weak internal pull-ups give unpressed keys a defined level.
set_property -dict { PACKAGE_PIN T19  IOSTANDARD LVCMOS33  PULLUP true } [get_ports { keys_tri_i[0] }];
set_property -dict { PACKAGE_PIN P19  IOSTANDARD LVCMOS33  PULLUP true } [get_ports { keys_tri_i[1] }];
set_property -dict { PACKAGE_PIN U20  IOSTANDARD LVCMOS33  PULLUP true } [get_ports { keys_tri_i[2] }];
set_property -dict { PACKAGE_PIN U19  IOSTANDARD LVCMOS33  PULLUP true } [get_ports { keys_tri_i[3] }];
set_property -dict { PACKAGE_PIN V20  IOSTANDARD LVCMOS33  PULLUP true } [get_ports { keys_tri_i[4] }];

# Accessory board LEDs (axi_gpio_0 channel 2), active high: 1 lights the LED
set_property -dict { PACKAGE_PIN H18  IOSTANDARD LVCMOS33 } [get_ports { leds_tri_o[0] }];
set_property -dict { PACKAGE_PIN K17  IOSTANDARD LVCMOS33 } [get_ports { leds_tri_o[1] }];
set_property -dict { PACKAGE_PIN E19  IOSTANDARD LVCMOS33 } [get_ports { leds_tri_o[2] }];
