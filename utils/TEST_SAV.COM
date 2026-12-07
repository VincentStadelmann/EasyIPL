$ SET NOON
$ SET DEFAULT DK0:[MICROCT.DATA.TMP.UKATKA]
$ context = 0
$ NEXT_FILE:
$ sav = F$SEARCH("*.SAV;0", context)
$ IF sav .EQS. "" THEN EXIT
$ IF F$PARSE(sav,,,"NAME") .LTS. "KWS_UKA_44611_75601" THEN GOTO NEXT_FILE
$
$ WRITE SYS$OUTPUT "=== Testing ''sav' ==="
$ BACKUP/LIST/REPAIR/NOASSIST 'sav'/SAVE_SET
$ result = $STATUS
$ WRITE SYS$OUTPUT "=== Status for ''sav': ''F$MESSAGE(result)' ==="
$ GOTO NEXT_FILE
