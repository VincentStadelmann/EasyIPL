$!*************************************** Easy_IPL *****************************************
$!
$! IMPORT_ISQS_NEW_SAMPLES.COM
$!
$! DESCRIPTION:
$!  Submit a batch job to create a sample and import each ISQ file in a directory.
$!
$! USAGE:
$!  @ez:IMPORT_ISQS_NEW_SAMPLES 'isq_directory'
$!
$! PARAMETERS:
$!  P1 : Directory containing the ISQ files
$!
$!******************************************************************************************
$
$ @ez:init
$
$ say "=========================================================="
$ say "!! IMPORT_ISQS_NEW_SAMPLES.COM"
$ say "=========================================================="
$
$ if (p1 .eqs. "") then goto usage
$
$ isq_directory = p1
$ log_stamp = f$cvtime(, "COMPARISON")
$ log_date = f$element(0, " ", log_stamp)
$ log_time = f$element(1, " ", log_stamp)
$ log_year = f$element(0, "-", log_date)
$ log_month = f$element(1, "-", log_date)
$ log_day = f$element(2, "-", log_date)
$ log_hour = f$element(0, ":", log_time)
$ log_minute = f$element(1, ":", log_time)
$ log_file = "SYS$SCRATCH:IMPORT_ISQS_" + f$getjpi("", "PID") + "_" + log_year + log_month + log_day + "_" + log_hour + log_minute + ".LOG"
$
$ say "!! Submitting ISQ import job to SYS$SLOW"
$ say "!! Log file: ''log_file'"
$ submit/notify/noprint/queue=sys$slow/priority=101 -
    ez:IMPORT_ISQS_NEW_SAMPLES_BATCH.COM -
    /parameters=("''isq_directory'","''log_file'") -
    /log='log_file'
$ submit_status = $status
$ if (.not. submit_status) then goto submit_error
$ say "!! Job submitted"
$ say "=========================================================="
$ exit
$
$ submit_error:
$ say "!! Job submission failed (status ''submit_status')."
$ say "=========================================================="
$ exit
$
$ usage:
$ say "!! Usage: @ez:IMPORT_ISQS_NEW_SAMPLES <ISQ_DIRECTORY>"
$ say "=========================================================="
$ exit
