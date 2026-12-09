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
$ say "!! DATA_LOGGER.COM:	 "
$ say "=========================================================="
$!*
$
$ if (p1 .eqs. "") then goto terminate
$ if (p2 .eqs. "") then goto terminate
$ if (p3 .eqs. "") then goto terminate
$ sh sym p1
$ sh sym p2
$ sh sym p3
$ sh sym p4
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
$
$ if (p4 .nes. "") then goto write_parameters
$ goto parameters_done
$
$ write_parameters:
$   __dl_index = 0
$
$ write_parameter_loop:
$   __dl_name = f$element(__dl_index,",",p4)
$   if (__dl_name .eqs. ",") then goto parameters_done
$   __dl_label = __dl_name + ": "
$   write/symbol output_file __dl_label &__dl_name
$   __dl_index = __dl_index + 1
$   goto write_parameter_loop
$
$ parameters_done:
$
$ close output_file
$ exit
$
$!#
$ say "!! DATA_LOGGER.COM: completed	 "
$ say "=========================================================="
$ exit
$
$
$ terminate:
$   @ez:helper DATA_LOGGER
$ exit