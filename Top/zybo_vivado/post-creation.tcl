#!/usr/bin/env tclsh

# Make wrapper for the block design and set it as the top-level module in the design sources
set wrapper_files [make_wrapper -files [get_files design_1.bd] -top]
add_files -norecurse $wrapper_files
set_property top design_1_wrapper [current_fileset]
