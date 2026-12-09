$!************************* EZ_IPL *****************************************
$!
$! DATA_LOGGER.COM
$!
$! COPYRIGHTS:
$!  Written by: Vincent Stadelmann
$!  Do not duplicate or distribute without written permission by author.
$!
$! DESCRIPTION:
$!  Append a timestamped script record and its parameters to a log file
$!
$! USAGE:
$!  @ez:data_logger 'outfile' 'scriptname' 'filename' "param1,param2,..."
$!
$! PARAMETERS:
$!  P1 : Output log filename
$!  P2 : Script name
$!  P3 : Input filename
$!  P4 : Comma-separated names of symbols containing parameter values
$!
$!***************************************************************************
$!
$ say = "write sys$output"
$ say " "
$ say "=========================================================="
$ say "!! DATA_LOGGER.COM:"
$ say "=========================================================="
$!*
$
$ sh sym ipl_misc*
$
$ if (p1 .eqs. "") then goto terminate
$ if (p2 .eqs. "") then goto terminate
$ if (p3 .eqs. "") then goto terminate
$
$ data_log_exists = f$search("''p1'")
$ if (data_log_exists .eqs. "")
$   then
$     open/write output_file 'p1'
$   else
$     open/append output_file 'p1'
$     write output_file "------------------------------------------------------------"
$ endif
$
$ write output_file "Script: ''p2'"
$ write output_file "File: ''p3'"
$ write output_file "Timestamp: ''f$time()'"
$ close output_file
$
$ if (p4 .eqs. "") then goto completed
$
$! Resolve parameter symbols in a temporary command procedure
$ call create__timestamp f_uid
$ create_cmd_file := sys$scratch:data_logger_'f_uid'.com
$ open/write createcmdfile 'create_cmd_file'
$ write createcmdfile "$ open/append output_file ''p1'"
$
$ __dl_index = 0
$
$ write_parameter_loop:
$   __dl_name = f$element(__dl_index,",",p4)
$   sh sym __dl_name
$   if (__dl_name .eqs. ",") then goto close_command_file
$   __dl_value = "'''__dl_name''"
$   sh sym __dl_value
$   __dl_command = "$ write output_file """ + __dl_name + ": ''" + __dl_name + "'" + """"
$   write createcmdfile __dl_command
$   __dl_index = __dl_index + 1
$   goto write_parameter_loop
$
$ close_command_file:
$ write createcmdfile "$ close output_file"
$ close createcmdfile
$ @'create_cmd_file'
$ delete 'create_cmd_file';*
$
$ completed:
$!#
$ say "!! DATA_LOGGER.COM: completed"
$ say "=========================================================="
$ exit
$
$ terminate:
$   @ez:helper DATA_LOGGER
$ exit
$
$ create__timestamp: subroutine
$   __time_stamp = f$edit(f$time(),"trim,compress")
$   __ts_date = f$element(0," ",__time_stamp)
$   __ts_time = f$element(1," ",__time_stamp)
$   __ts_hr = f$element(0,":",__ts_time)
$   __ts_min = f$element(1,":",__ts_time)
$   __ts_sec = f$element(2,":",__ts_time)
$   __ts_msec = f$element(1,".",__ts_sec)
$   __ts_sec = f$element(0,".",__ts_sec)
$   __time_stamp := '__ts_date'_'__ts_hr'-'__ts_min'-'__ts_sec'-'__ts_msec'
$   'p1' == __time_stamp
$ endsubroutine
