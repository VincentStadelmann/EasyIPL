$!*************************************** Easy_IPL *****************************************
$!
$! IMPORT_ISQS_NEW_SAMPLES_BATCH.COM
$!
$! DESCRIPTION:
$!  Create a sample and import each latest-version ISQ in a directory.
$!  This procedure is submitted by IMPORT_ISQS_NEW_SAMPLES.COM.
$!
$! PARAMETERS:
$!  P1 : Directory containing the ISQ files
$!  P2 : Batch log filename
$!
$!******************************************************************************************
$
$ @ez:init
$ on error then exit
$
$ if (p1 .eqs. "") then goto usage
$ if (p2 .eqs. "") then goto usage
$
$ isq_directory = p1
$ log_file = p2
$ eval_logfile2 == log_file
$ isq_list_file = "SYS$SCRATCH:IMPORT_ISQS_" + f$getjpi("", "PID") + ".LIS"
$ isq_search = f$search("''isq_directory'*.ISQ", 1)
$ if (isq_search .eqs. "") then goto no_isqs
$
$ say "=========================================================="
$ say "!! IMPORT_ISQS_NEW_SAMPLES_BATCH.COM"
$ say "!! ISQ directory: ''isq_directory'"
$ say "!! Batch log: ''log_file'"
$ say "=========================================================="
$
$! Capture the file list first because IMPORT_ISQ moves each ISQ.
$ open/write isq_list 'isq_list_file'
$ collect_isqs:
$   write/symbol isq_list isq_search
$   isq_search = f$search("''isq_directory'*.ISQ", 1)
$   if (isq_search .nes. "") then goto collect_isqs
$ close isq_list
$
$ open/read isq_list 'isq_list_file'
$ process_isqs:
$   read/end_of_file=complete isq_list isq_file
$   say "Processing ''isq_file'"
$   @ez:get_isq_header 'isq_file'
$   @ez:create_sample "''isq__samp_name'" newsample
$   @ez:import_isq 'isq_file' 'newsample__sampno' imported 'log_file'
$   goto process_isqs
$
$ complete:
$ close isq_list
$ delete 'isq_list_file';*
$ say "!! IMPORT_ISQS_NEW_SAMPLES_BATCH.COM: completed"
$ say "=========================================================="
$ exit
$
$ no_isqs:
$ say "!! No ISQ files found in ''isq_directory'."
$ exit
$
$ usage:
$ say "!! Usage: @ez:IMPORT_ISQS_NEW_SAMPLES_BATCH <ISQ_DIRECTORY> <LOG_FILE>"
$ exit
