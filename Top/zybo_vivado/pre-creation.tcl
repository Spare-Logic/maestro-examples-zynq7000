#!/usr/bin/env tclsh

# Install the Zybo Z7-20 board files from the Vivado board store (per user, on
# first run) and point Vivado at the store, so no user path lives in hog.conf.
set store [xhub::get_xstores xilinx_board_store]
set item_name digilentinc.com:xilinx_board_store:zybo-z7-20:1.2
if {[xhub::get_xitems -quiet -of_objects $store $item_name] eq ""} {
  xhub::refresh_catalog $store
}
set item [xhub::get_xitems -of_objects $store $item_name]
if {![get_property IS_INSTALLED $item]} {
  xhub::install $item
}
set_param board.repoPaths [file join [get_property LOCAL_ROOT_DIR $store] XilinxBoardStore Vivado [version -short] boards]
