$!*************************************** Easy_IPL *****************************************
$!
$! RESTORE_UKATKA.COM
$!
$! DESCRIPTION:
$!  Submit the UKATKA SAV restore procedure to SYS$SLOW.
$!
$! USAGE:
$!  @ez:RESTORE_UKATKA [save_set_to_resume_at]
$!
$! PARAMETERS:
$!  P1* : Exact save-set filename from RESTORE_UKATKA_BATCH.COM (*none)
$!
$!******************************************************************************************
$
$ say = "WRITE SYS$OUTPUT"
$ say "=========================================================="
$ say "!! RESTORE_UKATKA.COM"
$ say "=========================================================="
$
$ log_stamp = F$CVTIME(, "COMPARISON")
$ log_date = F$ELEMENT(0, " ", log_stamp)
$ log_time = F$ELEMENT(1, " ", log_stamp)
$ log_year = F$ELEMENT(0, "-", log_date)
$ log_month = F$ELEMENT(1, "-", log_date)
$ log_day = F$ELEMENT(2, "-", log_date)
$ log_hour = F$ELEMENT(0, ":", log_time)
$ log_minute = F$ELEMENT(1, ":", log_time)
$ log_file = "SYS$SCRATCH:RESTORE_UKATKA_" + F$GETJPI("", "PID") + "_" + log_year + log_month + log_day + "_" + log_hour + log_minute + ".LOG"
$
$ say "!! Submitting restore job to SYS$SLOW"
$ say "!! Log file: ''log_file'"
$
$ IF (P1 .EQS. "")
$ THEN
$   SUBMIT/NOTIFY/NOPRINT/QUEUE=SYS$SLOW/PRIORITY=101 -
        EZ:RESTORE_UKATKA_BATCH.COM -
        /LOG='log_file'
$   submit_status = $STATUS
$ ELSE
$   SUBMIT/NOTIFY/NOPRINT/QUEUE=SYS$SLOW/PRIORITY=101 -
        EZ:RESTORE_UKATKA_BATCH.COM -
        /PARAMETERS=("''P1'") -
        /LOG='log_file'
$   submit_status = $STATUS
$ ENDIF
$ IF (.NOT. submit_status) THEN GOTO SUBMIT_ERROR
$ say "!! Job submitted"
$ say "=========================================================="
$ EXIT
$
$ SUBMIT_ERROR:
$ say "!! Job submission failed (status ''submit_status')."
$ say "=========================================================="
$ EXIT
