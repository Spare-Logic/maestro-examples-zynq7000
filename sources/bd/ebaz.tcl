# EBAZ4205 block design: Zynq PS, blinky on the green LED, the red LED on a PS
# GPIO, and AXI GPIO for the keypad and LEDs of the accessory board.
#
# The PS has DDR3, UART1, SD0, NAND and ENET0. The IP101GA PHY is wired to PL
# pins, so ENET0 and its MDIO go through EMIO as 100 Mbit MII, and FCLK_CLK1
# drives the PHY's 25 MHz clock.
#
# axi_gpio_0 channel 1 reads the 5 keys (with an interrupt, so gpiomon works),
# channel 2 drives the 3 LEDs. Signals pass through uninverted.
#
# PS settings follow KeitetsuWorks/EBAZ4205 (MIT) and nightseas/ebit_z7010,
# which agree on DDR, MIO and clocks. Board delays are left at their defaults
# with DDR training on. Pins are in sources/xdc/ebaz.xdc.

set design_name ebaz

create_bd_design $design_name
current_bd_design $design_name

# ------------------------------------------------------------------
# Ports
# ------------------------------------------------------------------

set DDR      [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:ddrx_rtl:1.0 DDR]
set FIXED_IO [create_bd_intf_port -mode Master -vlnv xilinx.com:display_processing_system7:fixedio_rtl:1.0 FIXED_IO]
set mdio     [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:mdio_rtl:1.0 mdio]
set keys     [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 keys]
set leds     [create_bd_intf_port -mode Master -vlnv xilinx.com:interface:gpio_rtl:1.0 leds]

create_bd_port -dir I -type clk -freq_hz 25000000 mii_tx_clk
create_bd_port -dir I -type clk -freq_hz 25000000 mii_rx_clk
create_bd_port -dir O -from 0 -to 0 mii_tx_en
create_bd_port -dir O -from 3 -to 0 mii_txd
create_bd_port -dir I mii_rx_dv
create_bd_port -dir I -from 3 -to 0 mii_rxd
create_bd_port -dir O -type clk phy_clk
create_bd_port -dir O led_blink
create_bd_port -dir O -from 0 -to 0 led_red_n

# ------------------------------------------------------------------
# Zynq PS
# ------------------------------------------------------------------

set ps7 [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0]
set_property -dict [list \
  CONFIG.PCW_CRYSTAL_PERIPHERAL_FREQMHZ {33.333333} \
  CONFIG.PCW_APU_PERIPHERAL_FREQMHZ {666.666666} \
  CONFIG.PCW_PRESET_BANK0_VOLTAGE {LVCMOS 3.3V} \
  CONFIG.PCW_PRESET_BANK1_VOLTAGE {LVCMOS 3.3V} \
  CONFIG.PCW_UIPARAM_DDR_PARTNO {MT41K128M16 JT-125} \
  CONFIG.PCW_UIPARAM_DDR_BUS_WIDTH {16 Bit} \
  CONFIG.PCW_UIPARAM_DDR_FREQ_MHZ {533.333333} \
  CONFIG.PCW_UIPARAM_DDR_TRAIN_WRITE_LEVEL {1} \
  CONFIG.PCW_UIPARAM_DDR_TRAIN_READ_GATE {1} \
  CONFIG.PCW_UIPARAM_DDR_TRAIN_DATA_EYE {1} \
  CONFIG.PCW_NAND_PERIPHERAL_ENABLE {1} \
  CONFIG.PCW_UART1_PERIPHERAL_ENABLE {1} \
  CONFIG.PCW_UART1_UART1_IO {MIO 24 .. 25} \
  CONFIG.PCW_SD0_PERIPHERAL_ENABLE {1} \
  CONFIG.PCW_SD0_SD0_IO {MIO 40 .. 45} \
  CONFIG.PCW_SD0_GRP_CD_ENABLE {1} \
  CONFIG.PCW_SD0_GRP_CD_IO {MIO 34} \
  CONFIG.PCW_ENET0_PERIPHERAL_ENABLE {1} \
  CONFIG.PCW_ENET0_ENET0_IO {EMIO} \
  CONFIG.PCW_ENET0_GRP_MDIO_ENABLE {1} \
  CONFIG.PCW_ENET0_GRP_MDIO_IO {EMIO} \
  CONFIG.PCW_ENET0_PERIPHERAL_CLKSRC {External} \
  CONFIG.PCW_ENET0_PERIPHERAL_FREQMHZ {100 Mbps} \
  CONFIG.PCW_GPIO_MIO_GPIO_ENABLE {1} \
  CONFIG.PCW_GPIO_EMIO_GPIO_ENABLE {1} \
  CONFIG.PCW_GPIO_EMIO_GPIO_IO {1} \
  CONFIG.PCW_USE_M_AXI_GP0 {1} \
  CONFIG.PCW_USE_FABRIC_INTERRUPT {1} \
  CONFIG.PCW_IRQ_F2P_INTR {1} \
  CONFIG.PCW_FPGA_FCLK0_ENABLE {1} \
  CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {50} \
  CONFIG.PCW_EN_CLK1_PORT {1} \
  CONFIG.PCW_FPGA_FCLK1_ENABLE {1} \
  CONFIG.PCW_FPGA1_PERIPHERAL_FREQMHZ {25} \
  CONFIG.PCW_EN_RST0_PORT {1} \
] $ps7

# ------------------------------------------------------------------
# MII: the GEM speaks GMII; the PHY uses the low 4 data bits
# ------------------------------------------------------------------

set txd_slice [create_bd_cell -type inline_hdl -vlnv xilinx.com:inline_hdl:ilslice:1.0 txd_slice]
set_property -dict [list CONFIG.DIN_WIDTH {8} CONFIG.DIN_FROM {3} CONFIG.DIN_TO {0}] $txd_slice

set rxd_high [create_bd_cell -type inline_hdl -vlnv xilinx.com:inline_hdl:ilconstant:1.0 rxd_high]
set_property -dict [list CONFIG.CONST_WIDTH {4} CONFIG.CONST_VAL {0}] $rxd_high

set rxd_concat [create_bd_cell -type inline_hdl -vlnv xilinx.com:inline_hdl:ilconcat:1.0 rxd_concat]
set_property -dict [list CONFIG.NUM_PORTS {2} CONFIG.IN0_WIDTH {4} CONFIG.IN1_WIDTH {4}] $rxd_concat

# ------------------------------------------------------------------
# Blinky and LEDs
# ------------------------------------------------------------------

set proc_sys_reset_0 [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0]

set blinky_0 [create_bd_cell -type module -reference blinky_wrap blinky_0]
set_property CONFIG.CLOCK_HZ {50000000} $blinky_0

# The red LED (active low) is on EMIO GPIO 0, which Linux sees as line 54 of
# the PS GPIO controller. The device tree makes it a heartbeat LED.

# ------------------------------------------------------------------
# AXI GPIO: keypad and LEDs on the accessory board
# ------------------------------------------------------------------

set smartconnect_0 [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 smartconnect_0]
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI {1}] $smartconnect_0

set axi_gpio_0 [create_bd_cell -type ip -vlnv xilinx.com:ip:axi_gpio:2.0 axi_gpio_0]
set_property -dict [list \
  CONFIG.C_GPIO_WIDTH {5} \
  CONFIG.C_ALL_INPUTS {1} \
  CONFIG.C_INTERRUPT_PRESENT {1} \
  CONFIG.C_IS_DUAL {1} \
  CONFIG.C_GPIO2_WIDTH {3} \
  CONFIG.C_ALL_OUTPUTS_2 {1} \
] $axi_gpio_0

# ------------------------------------------------------------------
# Connections
# ------------------------------------------------------------------

connect_bd_intf_net [get_bd_intf_ports DDR] [get_bd_intf_pins processing_system7_0/DDR]
connect_bd_intf_net [get_bd_intf_ports FIXED_IO] [get_bd_intf_pins processing_system7_0/FIXED_IO]
connect_bd_intf_net [get_bd_intf_ports mdio] [get_bd_intf_pins processing_system7_0/MDIO_ETHERNET_0]

connect_bd_net [get_bd_ports mii_tx_clk] [get_bd_pins processing_system7_0/ENET0_GMII_TX_CLK]
connect_bd_net [get_bd_ports mii_rx_clk] [get_bd_pins processing_system7_0/ENET0_GMII_RX_CLK]
connect_bd_net [get_bd_ports mii_tx_en] [get_bd_pins processing_system7_0/ENET0_GMII_TX_EN]
connect_bd_net [get_bd_pins processing_system7_0/ENET0_GMII_TXD] [get_bd_pins txd_slice/Din]
connect_bd_net [get_bd_pins txd_slice/Dout] [get_bd_ports mii_txd]
connect_bd_net [get_bd_ports mii_rx_dv] [get_bd_pins processing_system7_0/ENET0_GMII_RX_DV]
connect_bd_net [get_bd_ports mii_rxd] [get_bd_pins rxd_concat/In0]
connect_bd_net [get_bd_pins rxd_high/dout] [get_bd_pins rxd_concat/In1]
connect_bd_net [get_bd_pins rxd_concat/dout] [get_bd_pins processing_system7_0/ENET0_GMII_RXD]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK1] [get_bd_ports phy_clk]

connect_bd_net [get_bd_pins processing_system7_0/FCLK_CLK0] \
  [get_bd_pins processing_system7_0/M_AXI_GP0_ACLK] \
  [get_bd_pins proc_sys_reset_0/slowest_sync_clk] \
  [get_bd_pins smartconnect_0/aclk] \
  [get_bd_pins axi_gpio_0/s_axi_aclk] \
  [get_bd_pins blinky_0/clk_i]
connect_bd_net [get_bd_pins processing_system7_0/FCLK_RESET0_N] [get_bd_pins proc_sys_reset_0/ext_reset_in]
connect_bd_net [get_bd_pins proc_sys_reset_0/interconnect_aresetn] [get_bd_pins smartconnect_0/aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] \
  [get_bd_pins axi_gpio_0/s_axi_aresetn] \
  [get_bd_pins blinky_0/rst_ni]
connect_bd_net [get_bd_pins blinky_0/led_o] [get_bd_ports led_blink]
connect_bd_net [get_bd_pins processing_system7_0/GPIO_O] [get_bd_ports led_red_n]

connect_bd_intf_net [get_bd_intf_pins processing_system7_0/M_AXI_GP0] [get_bd_intf_pins smartconnect_0/S00_AXI]
connect_bd_intf_net [get_bd_intf_pins smartconnect_0/M00_AXI] [get_bd_intf_pins axi_gpio_0/S_AXI]
connect_bd_intf_net [get_bd_intf_pins axi_gpio_0/GPIO] [get_bd_intf_ports keys]
connect_bd_intf_net [get_bd_intf_pins axi_gpio_0/GPIO2] [get_bd_intf_ports leds]
connect_bd_net [get_bd_pins axi_gpio_0/ip2intc_irpt] [get_bd_pins processing_system7_0/IRQ_F2P]

# Same address as the Zybo's button GPIO
assign_bd_address -offset 0x41200000 -range 0x00010000 \
  -target_address_space [get_bd_addr_spaces processing_system7_0/Data] \
  [get_bd_addr_segs axi_gpio_0/S_AXI/Reg] -force

validate_bd_design
save_bd_design
