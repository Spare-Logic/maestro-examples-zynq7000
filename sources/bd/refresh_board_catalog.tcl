# Re-apply board properties in the order Vivado requires before the
# block-design Tcl script is sourced.
#
# Hog's ConfigureProperties iterates over a dict whose insertion order puts
# BOARD_CONNECTIONS before BOARD_PART_REPO_PATHS / BOARD_PART, so the
# carrier-connector interfaces (e.g. som240_1_connector_User_led) are not
# registered when the BD script runs.  Re-applying them here in the correct
# order fixes that.  Values come from the global Tcl vars Hog sets from
# hog.conf (create_project.tcl ~line 1177) so hog.conf remains the single
# source of truth.

if {[info exists ::BOARD_PART_REPO_PATHS]} {
    set_property BOARD_PART_REPO_PATHS $::BOARD_PART_REPO_PATHS [current_project]
}
if {[info exists ::BOARD_PART]} {
    set_property BOARD_PART $::BOARD_PART [current_project]
}
if {[info exists ::BOARD_CONNECTIONS]} {
    set_property BOARD_CONNECTIONS $::BOARD_CONNECTIONS [current_project]
}
