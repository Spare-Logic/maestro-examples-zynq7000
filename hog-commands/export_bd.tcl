set ::hog_command {
  NAME {export_bd}

  DESCRIPTION "Export a .tcl script for each block design .bd in the project."

  IDE "vivado 2025.2"

  OPTIONS {}

  CUSTOM_OPTIONS {
    {output_dir.arg "" "Output directory for the exported .tcl scripts."}
    {top_design.arg "design_1" "Top-level design name."}
  }

  SCRIPT {
    set project_dir [file normalize [file join $repo_path Projects $project_name]]
    set project_leaf [file tail $project_name]
    set project_file [file join $project_dir "${project_leaf}.xpr"]

    set output_dir [dict get $list_of_options output_dir]
    set top [dict get $list_of_options top_design]
    if {$output_dir eq ""} {
      set output_dir [file join $repo_path sources bd]
    }
    set output_dir [file normalize $output_dir]

    if {![file exists $project_file]} {
      error "Vivado project not found: $project_file."
    }

    file mkdir $output_dir

    Msg Info "Exporting block designs from project: $project_file"
    Msg Info "  Output directory: $output_dir"
    Msg Info "  Top-level design: $top"

    if {[current_project -quiet] ne ""} {
      close_project
    }

    # Writable: validate_bd_design / save_bd_design / generate_target need it.
    open_project $project_file

    # Close any already-open designs so each BD is validated on its own.
    foreach d [get_bd_designs -quiet] {
      close_bd_design $d
    }

    set bd_files {}
    foreach bd_file [get_files *.bd] {
      # Skip generated nested copies (e.g. rp_inst_0 under .gen)
      if {[string first ".gen/" $bd_file] >= 0} {
        continue
      }
      lappend bd_files $bd_file
    }

    # Write referenced/leaf BDs before parents (rm_* before design_1).
    foreach bd_file [lsort -decreasing $bd_files] {
      set bd_name [file rootname [file tail $bd_file]]
      set tcl_path [file join $output_dir ${bd_name}.tcl]

      if {[string equal $top $bd_name]} {
        Msg Info "Skipping top module $top (handled last)"
        continue
      }

      Msg Info "Writing $tcl_path from $bd_file"
      open_bd_design $bd_file

      # -force: validation done only as a BDC dependency is skipped otherwise,
      # and write_bd_tcl then omits validate_bd_design (breaks container recreate).
      Msg Info "Validating design $bd_name"
      validate_bd_design -force
      save_bd_design

      # Fresh RM variants need output products before the parent BDC can
      # instantiate them; otherwise validate of the top reports
      # "rm_N.bd is not validated".
      Msg Info "Generating targets for $bd_name"
      generate_target all [get_files $bd_file]

      write_bd_tcl -force $tcl_path
      close_bd_design [current_bd_design]
    }

    set top_bd [lindex [get_files */${top}.bd] 0]
    if {$top_bd eq ""} {
      error "Top-level BD '$top' not found in project."
    }

    set top_tcl [file join $output_dir ${top}.tcl]
    Msg Info "Writing $top_tcl from $top_bd"
    open_bd_design $top_bd

    Msg Info "Validating design $top"
    validate_bd_design -force
    save_bd_design

    write_bd_tcl -force $top_tcl
    close_bd_design [current_bd_design]

    close_project
    Msg Info "Block design export complete."
  }

  NO_EXIT 0
}
