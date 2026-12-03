$!
$!         _/_/_/  _/_/_/    _/
$!          _/    _/    _/  _/           Image Processing Language
$!         _/    _/_/_/    _/            Scanco Medical
$!        _/    _/        _/             (c)
$!     _/_/_/  _/        _/_/_/_/
$!
$!
$! IPLV6_JSW_AUTOCONTOUR.COM
$! Generates autocontours (prox and distal) of a joint.
$! Tested on IPL 64-bit Version V5.42
$!
$! Revision History:
$! V1.0 18-SEPT-2017 V. Stadelmann
$! V1.1 02-SEPT-2018 V. Stadelmann
$!
$!======================    Revision history:    ====================
$!
$! 2010 Implementation Andrew Burghardt (UCSF)
$! 		Publication of results based on this software should reference:
$! 		Burghardt AJ et al. Ann Biomed Eng. 2013 Dec 41(12):2553-64$! - Revision KS Stok 2015
$! 2016 Revision Vincent Stadelmann
$!		> removed reference to MCP
$!		> inputs/outputs renamed to fit UCT_EVALUATION_V6
$!		> Proximal/distal naming instead of carpal/phalange naming (for use with other joints)
$! 2018 Revision Vincent Stadelmann
$!		> added a test on ZDIM if ZPOS are equals.
$!
$!================    Breakdown of the script    ====================
$!
$! STEP 1: Create masks to separate the two main bones
$! STEP 2: Determine proximal bone from distal bone in tmp files based on zpos in header
$! STEP 3: Create total joint then individual proximal and distal seg_N.aim
$! STEP 4: Create total joint and individual proximal and distal mask_N.aim
$!
$!=======================    Arguments    ===========================
$!
$! dilate/erode bone    = ipl_misc1_2 ! was ipl_misc1_0
$! border       		= ipl_misc1_3 ! was ipl_misc1_1
$! dilate/erode joint   = ipl_misc1_4 ! was ipl_misc1_2
$! periosteal peel      = ipl_misc1_5 ! was ipl_misc1_3
$! lh_seg_file          = ipl_segaim      "_LH_SEG.AIM" this is the segmented file with fine bone structure
$!
$!=======================    Filenames    ===========================
$!
$ split_gobj    = EVAL_DIR + EVAL_FNAME + "_SPLIT.GOBJ"
$ mask_gobj     = EVAL_DIR + EVAL_FNAME + "_MASK.GOBJ"
$ joint_file    = EVAL_DIR + EVAL_FNAME + "_JOINT.AIM"
$ joint_gobj    = EVAL_DIR + EVAL_FNAME + "_JOINT.GOBJ"
$ col_joint_file= EVAL_DIR + EVAL_FNAME + "_COLORED_JOINT.AIM"
$!
$ dstseg_file   = EVAL_DIR + EVAL_FNAME + "_DSTSEG.AIM"
$ dstmask_file  = EVAL_DIR + EVAL_FNAME + "_DSTMASK.AIM"
$ dstmask_gobj  = EVAL_DIR + EVAL_FNAME + "_DSTMASK.GOBJ"
$ dst_file      = EVAL_DIR + EVAL_FNAME + "_DST.AIM"
$ dst_gobj      = EVAL_DIR + EVAL_FNAME + "_DST.GOBJ"
$!
$ prxseg_file   = EVAL_DIR + EVAL_FNAME + "_PRXSEG.AIM"
$ prxmask_file  = EVAL_DIR + EVAL_FNAME + "_PRXMASK.AIM"
$ prxmask_gobj  = EVAL_DIR + EVAL_FNAME + "_PRXMASK.GOBJ"
$ prx_file      = EVAL_DIR + EVAL_FNAME + "_PRX.AIM"
$ prx_gobj      = EVAL_DIR + EVAL_FNAME + "_PRX.GOBJ"
$!
$ tmp1_file     = EVAL_DIR + EVAL_FNAME + "_TMP1.AIM"
$ tmp2_file     = EVAL_DIR + EVAL_FNAME + "_TMP2.AIM"
$ tmp1_gobj     = EVAL_DIR + EVAL_FNAME + "_TMP1.GOBJ"
$ tmp2_gobj     = EVAL_DIR + EVAL_FNAME + "_TMP2.GOBJ"
$!
$ SH SYM *_FILE
$ SH SYM *_GOBJ
$!
$! Inserted IPL code for manual separation of the proximal bone and distal bone when
$! necessary - Simply search for the _SPLIT_X.GOBJ file, if found inserted
$! additional gobjmask operation
$!
$  SPLIT_EXISTS = F$SEARCH("''split_gobj'")
$  IF SPLIT_EXISTS .NES. ""
$  THEN
$    DO_MANUAL_SEPARATION = "/gobj_maskaimpeel_ow tmp ''split_gobj' 0"
$  ELSE
$    DO_MANUAL_SEPARATION = "/exa tmp geo"
$  ENDIF
$  SHOW SYM DO_MANUAL_SEPARATION
$!
$ IPL_BATCH
!!==========================================================
!! STEP 1: Separate proximal bone and distal bone ROIs
!!==========================================================

/db_scanco_activate
  -write                     false

/read
  -name                      S1_org
  -filename                  "ipl_aim

/bounding_box_cut
  -input                     S1_org
  -output                    S1_box
  -z_only                    false
  -border                    "ipl_misc1_3 "ipl_misc1_3 "ipl_support1

!! Border in z put into offset then, will be mirrored later
/offset_add
  -input                     S1_box
  -add_offset                0 0 "ipl_support1

/rename
  -old_name                  S1_box
  -new_name                  S1_org

!! mirror out slices that will be stolen in gauss
/fill_offset_duplicate
  -input                     S1_org

/seg_gauss
  -input                     S1_org
  -output                    S1_seg
  -sigma                     "ipl_sigma1
  -support                   "ipl_support1
  -lower_in_perm_aut_al      "ipl_lower1
  -upper_in_perm_aut_al      "ipl_upper1
  -value_in_range            127
  -unit                      "ipl_unit1

/delete
  -name                      S1_org

!! isolate joint of interest
/gobj_maskaimpeel_ow
  -input_output              S1_seg
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0


!!extract the larger bone only
/cl_rank_extract
  -input                     S1_seg
  -output                    tmp
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

!!
!! IF necessary, apply proximal bone mask for manual separation (see above)
"DO_MANUAL_SEPARATION

/rename
  -old_name                  tmp
  -new_name                  S1_cl

/bounding_box_cut
  -input                     S1_cl
  -output                    S1_box
  -z_only                    false
  -border                    0 0 0

/gobj_to_aim
  -gobj_filename             "ipl_gobj0
  -output                    S1_blank
  -peel_iter                 0

/set_value
  -input                     S1_blank
  -value_object              0
  -value_background          0

/concat
  -input1                    S1_box
  -input2                    S1_blank
  -output                    S1_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/copy
  -in                        S1_cl
  -out                       S1_cl1

/bounding_box_cut
  -input                     S1_cl
  -output                    S1_box
  -z_only                    false
  -border                    0 0 "ipl_misc1_2

!! add back full z volume
/concat
  -input1                    S1_box
  -input2                    S1_blank
  -output                    S1_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

!! border in z put into offset then, will be mirrored later
/offset_add
  -input                     S1_cl
  -add_offset                0 0 "ipl_misc1_2

!! mirror out slices that will be stolen in gauss
/fill_offset_duplicate
  -input                     S1_cl

!! dilate the bone to close off holes in the cortex
/dilation
  -input                     S1_cl
  -output                    S1_dilate
  -dilate_distance           "ipl_misc1_2
  -continuous_at_boundary    0 0 1
  -use_previous_margin       false
  -metric                    101

!! image now bigger by 'ipl_misc1_2' distance

!! invert the image so the bone is black, background is white
/set_value
  -input                     S1_dilate
  -value_object              0
  -value_background          127

!! extract the region around the bone (gets rid of bone interior)
/cl_ow_rank_extract
  -input_output              S1_dilate
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

!! invert the image back to normal
/set_value
  -input                     S1_dilate
  -value_object              0
  -value_background          127

!! erode back dilated bone volume (also gets rid of noise in background)
/erosion
  -input                     S1_dilate
  -output                    S1_tmp1
  -erode_distance            "ipl_misc1_2
  -use_previous_margin       true
  -metric                    101

!! mask to actual z-range
/gobj_maskaimpeel_ow
  -input_output              S1_tmp1
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0

/bounding_box_cut
  -input                     S1_tmp1
  -output                    S1_box
  -z_only                    false
  -border                    0 0 0

/rename
  -old_name                  S1_box
  -new_name                  S1_tmp1

/write_v020
  -name                      S1_tmp1
  -filename                  "tmp1_file
  -compress_type             bin
  -version_020               true

/togobj_from_aim
  -input                     S1_tmp1
  -gobj_filename             "tmp1_gobj
  -min_elements              0
  -max_elements              0
  -curvature_smooth          1

!! extract the smaller bone only
/subtract_aims
  -input1                    S1_seg
  -input2                    S1_cl1
  -output                    S1_cl2

/cl_rank_extract
  -input                     S1_cl2
  -output                    S1_cl
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

/bounding_box_cut
  -input                     S1_cl
  -output                    S1_box
  -z_only                    false
  -border                    0 0 0

/gobj_to_aim
  -gobj_filename             "ipl_gobj0
  -output                    S1_blank
  -peel_iter                 0

/set_value
  -input                     S1_blank
  -value_object              0
  -value_background          0

/concat
  -input1                    S1_box
  -input2                    S1_blank
  -output                    S1_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/bounding_box_cut
  -input                     S1_cl
  -output                    S1_box
  -z_only                    false
  -border                    0 0 "ipl_misc1_2

!! add back full z volume
/concat
  -input1                    S1_box
  -input2                    S1_blank
  -output                    S1_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

!! border in z put into offset then, will be mirrored later
/offset_add
  -input                     S1_cl
  -add_offset                0 0 "ipl_misc1_2

!! mirror out slices that will be stolen in gauss
/fill_offset_duplicate
  -input                     S1_cl

!! dilate the bone to close off holes in the cortex
/dilation
  -input                     S1_cl
  -output                    S1_dilate
  -dilate_distance           "ipl_misc1_2
  -continuous_at_boundary    0 0 1
  -use_previous_margin       false
  -metric                    101
!! image now bigger by 'ipl_misc1_2' distance

!invert the image so the bone is black, background is white

/set_value
  -input                     S1_dilate
  -value_object              0
  -value_background          127

!! extract the region around the bone (gets rid of bone interior)
/cl_ow_rank_extract
  -input_output              S1_dilate
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

!! invert the image back to normal
/set_value
  -input                     S1_dilate
  -value_object              0
  -value_background          127

!! erode back dilated bone volume (also gets rid of noise in background)
/erosion
  -input                     S1_dilate
  -output                    S1_tmp2
  -erode_distance            "ipl_misc1_2
  -use_previous_margin       true
  -metric                    101

!! mask to actual z-range
/gobj_maskaimpeel_ow
  -input_output              S1_tmp2
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0

/copy
  -in                        S1_tmp2
  -out                       S1_common

!!find possible overlap between tmp1 and tmp2 and remove from tmp2
/gobj_maskaimpeel_ow
  -input_output              S1_common
  -gobj_filename             "tmp1_file
  -peel_iter                 0

/subtract_aims
  -input1                    S1_tmp2
  -input2                    S1_common
  -output                    S1_fix

/rename
  -old_name                  S1_fix
  -new_name                  S1_tmp2

/bounding_box_cut
  -input                     S1_tmp2
  -output                    S1_box
  -z_only                    false
  -border                    0 0 0

/rename
  -old_name                  S1_box
  -new_name                  S1_tmp2

/write_v020
  -name                      S1_tmp2
  -filename                  "tmp2_file
  -compress_type             bin
  -version_020               true

/togobj_from_aim
  -input                     S1_tmp2
  -gobj_filename             "tmp2_gobj
  -min_elements              0
  -max_elements              0
  -curvature_smooth          1

..
$!==========================================================
$!STEP 2: Determine proximal bone from distal bone in tmp
$!        files based on zpos in header
$!==========================================================
$!
$! For first tmp file
$ PIPE AIX 'TMP1_FILE' | SEARCH SYS$INPUT "!> pos" | (READ SYS$INPUT line ; DEFINE/JOB line_log &line)
$ line_sym = F$TRNLNM("line_log")
$ line_sym = F$EDIT(line_sym,"TRIM,COMPRESS")
$ TMP1_ZPOS = F$INTEGER(F$ELEMENT(4," ",line_sym))
$ DEASSIGN/JOB line_log
$
$ PIPE AIX 'TMP1_FILE' | SEARCH SYS$INPUT "!> dim" | (READ SYS$INPUT line ; DEFINE/JOB line_log &line)
$ line_sym = F$TRNLNM("line_log")
$ line_sym = F$EDIT(line_sym,"TRIM,COMPRESS")
$ TMP1_ZDIM = F$INTEGER(F$ELEMENT(4," ",line_sym))
$ DEASSIGN/JOB line_log
$
$! For second tmp file
$ PIPE AIX 'TMP2_FILE' | SEARCH SYS$INPUT "!> pos" | (READ SYS$INPUT line ; DEFINE/JOB line_log &line)
$ line_sym = F$TRNLNM("line_log")
$ line_sym = F$EDIT(line_sym,"TRIM,COMPRESS")
$ TMP2_ZPOS = F$INTEGER(F$ELEMENT(4," ",line_sym))
$ DEASSIGN/JOB line_log
$
$ PIPE AIX 'TMP2_FILE' | SEARCH SYS$INPUT "!> dim" | (READ SYS$INPUT line ; DEFINE/JOB line_log &line)
$ line_sym = F$TRNLNM("line_log")
$ line_sym = F$EDIT(line_sym,"TRIM,COMPRESS")
$ TMP2_ZDIM = F$INTEGER(F$ELEMENT(4," ",line_sym))
$ DEASSIGN/JOB line_log
$
$ SH SYM TMP*_Z*
$
$! Rename tmp files as either pseg (distal bones) or mseg (proximal bone)
$! Assumption: distal bones is distal (zpos at or near 0) relative to proximal bone (zpos in middle)
$! If both zpos = 0: take DIMZ as reference (ie center of gravity )
$
$
$ IF ((TMP1_ZPOS .EQ. 0) .AND. (TMP2_ZPOS .EQ. 0))
$ THEN
$  WRITE SYS$OUTPUT "ERROR: ZPOS zero for distal bone and proximal bone... using ZDIM"
$  GOTO USE_ZDIM
$ ELSE
$   IF (TMP2_ZPOS .LT. TMP1_ZPOS)
$   THEN
$  	  WRITE SYS$OUTPUT "Renaming TMP2 into distal bone, and TMP1 into proximal bone"
$     RENAME 'TMP2_FILE' 'DSTMASK_FILE'
$     RENAME 'TMP1_FILE' 'PRXMASK_FILE'
$     RENAME 'TMP2_GOBJ' 'DSTMASK_GOBJ'
$     RENAME 'TMP1_GOBJ' 'PRXMASK_GOBJ'
$  	  GOTO DONT_USE_ZDIM
$   ELSE
$     IF (TMP2_ZPOS .GT. TMP1_ZPOS)
$     THEN
$  	  	WRITE SYS$OUTPUT "Renaming TMP1 into distal bone, and TMP2 into proximal bone"
$       RENAME 'TMP1_FILE' 'DSTMASK_FILE'
$       RENAME 'TMP2_FILE' 'PRXMASK_FILE'
$       RENAME 'TMP1_GOBJ' 'DSTMASK_GOBJ'
$       RENAME 'TMP2_GOBJ' 'PRXMASK_GOBJ'
$  	    GOTO DONT_USE_ZDIM
$     ELSE
$       WRITE SYS$OUTPUT "ERROR: ZPOS match for distal bone and proximal bone!?"
$       EXIT
$     ENDIF
$   ENDIF
$ ENDIF
$
$ USE_ZDIM:
$ IF (TMP1_ZDIM .EQ. TMP2_ZDIM)
$ THEN
$  WRITE SYS$OUTPUT "ERROR: ZPOS zero for distal bone and proximal bone and ZDIM equals."
$  EXIT
$ ELSE
$   IF (TMP2_ZDIM .LT. TMP1_ZDIM)
$   THEN
$  	  WRITE SYS$OUTPUT "Renaming TMP2 into distal bone, and TMP1 into proximal bone"
$     RENAME 'TMP2_FILE' 'DSTMASK_FILE'
$     RENAME 'TMP1_FILE' 'PRXMASK_FILE'
$     RENAME 'TMP2_GOBJ' 'DSTMASK_GOBJ'
$     RENAME 'TMP1_GOBJ' 'PRXMASK_GOBJ'
$   ELSE
$     IF (TMP2_ZDIM .GT. TMP1_ZDIM)
$     THEN
$  	  	WRITE SYS$OUTPUT "Renaming TMP1 into distal bone, and TMP2 into proximal bone"
$       RENAME 'TMP1_FILE' 'DSTMASK_FILE'
$       RENAME 'TMP2_FILE' 'PRXMASK_FILE'
$       RENAME 'TMP1_GOBJ' 'DSTMASK_GOBJ'
$       RENAME 'TMP2_GOBJ' 'PRXMASK_GOBJ'
$     ELSE
$       WRITE SYS$OUTPUT "ERROR: ZPOS zero for distal bone and proximal bone and ZDIM equals?!?!"
$       EXIT
$     ENDIF
$   ENDIF
$ ENDIF
$
$ DONT_USE_ZDIM:
$
$!
$ IPL_BATCH

!!=====================================================
!! STEP 3: Generate combined and individual _SEG.AIM's
!!=====================================================

/db_scanco_activate
  -write                     false

!! First create combined _MASK_X.GOBJ
/gobj_join
  -in1_gobj_filename         "prxmask_gobj
  -in2_gobj_filename         "dstmask_gobj
  -out_gobj_filename         "mask_gobj

!! Now on with generating _SEG_X.AIM
/read
  -name                      S2_seg
  -filename                  "ipl_segaim

/gobj_maskaimpeel_ow
  -input_output              S2_seg
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0

/bound
  -input                     S2_seg
  -output                    S2_box
  -z_only                    false
  -border                    "ipl_misc1_3 "ipl_misc1_3 0

/rename
  -old_name                  S2_box
  -new_name                  S2_seg

!! write out distal bone seg aim

/copy
  -in                        S2_seg
  -out                       S2_dseg

/gobj_maskaimpeel_ow
  -input_output              S2_dseg
  -gobj_filename             "dstmask_gobj
  -peel_iter                 0

/cl_ow_rank_extract
  -input_output              S2_dseg
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

/write_v020
  -name                      S2_dseg
  -filename                  "dstseg_file
  -compress_type             bin
  -version_020               true

!! write out proximal bone seg aim

/copy
  -in                        S2_seg
  -out                       S2_pseg

/gobj_maskaimpeel_ow
  -input_output              S2_pseg
  -gobj_filename             "prxmask_gobj
  -peel_iter                 0

/cl_ow_rank_extract
  -input_output              S2_pseg
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127

/write_v020
  -name                      S2_pseg
  -filename                  "prxseg_file
  -compress_type             bin
  -version_020               true

!! writing out joint seg aim with proximal bone and first distal bone

/add_aims
  -input1                    S2_dseg
  -input2                    S2_pseg
  -output                    S2_seg

/write_v020
  -name                      S2_seg
  -filename                  "ipl_fname0
  -compress_type             bin
  -version_020               true

..
$!
$ IPL_BATCH
!!============================================
!! STEP 4: Extract the joint periosteal surfaces
!!============================================

/db_scanco_activate
  -write                     false

!!============================================
!! STEP 4.1: Distal bone
!!============================================
/read
  -name                      S3_seg
  -filename                  "dstseg_file

/gobj_to_aim
  -gobj_filename             "ipl_gobj0
  -output                    S3_gobj
  -peel_iter                 0

/set_value
  -input                     S3_gobj
  -value_object              0
  -value_background          0

/concat
  -input1                    S3_gobj
  -input2                    S3_seg
  -output                    S3_tmp
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/rename
  -old_name                  S3_tmp
  -new_name                  S3_seg

!! add peeled auto mask from previous steps to fill most of the bg

/gobj_to_aim
  -gobj_filename             "dstmask_gobj
  -output                    S3_mask
  -peel_iter                 "ipl_misc1_5

/add_aims
  -input1                    S3_mask
  -input2                    S3_seg
  -output                    S3_segmask

/rename
  -old_name                  S3_segmask
  -new_name                  S3_seg

/delete
  -name                      S3_mask

/bounding_box_cut
  -input                     S3_seg
  -output                    S3_box
  -z_only                    false
  -border                    0 0 "ipl_misc1_2

!! add back full z volume

/concat
  -input1                    S3_box
  -input2                    S3_gobj
  -output                    S3_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/delete
  -name                      S3_gobj

!! border in z put into offset then, will be mirrored later

/offset_add
  -input                     S3_cl
  -add_offset                0 0 "ipl_misc1_2

!! mirror out slices that will be stolen in gauss

/fill_offset_duplicate
  -input                     S3_cl

/rename
  -old_name                  S3_cl
  -new_name                  S3_seg

!! dilate the bone to close off holes in the cortex

/dilation
  -input                     S3_seg
  -output                    S3_dilate
  -dilate_distance           "ipl_misc1_2
  -continuous_at_boundary    0 0 1
  -use_previous_margin       false
  -metric                    101

/delete
  -name                      S3_border

!! invert the image so the bone is black, background is white

/set_value
  -input                     S3_dilate
  -value_object              0
  -value_background          127

!! extract the region around the bone (gets rid of bone interior)

/cl_ow_rank_extract
  -input_output              S3_dilate
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127
  -topology                  6

!! invert the image back to normal

/set_value
  -input                     S3_dilate
  -value_object              0
  -value_background          127

!! back-erode bone to original size

/erosion
  -input                     S3_dilate
  -output                    S3_erode
  -erode_distance            "ipl_misc1_2
  -use_previous_margin       true
  -metric                    101

/gobj_maskaimpeel_ow
  -input_output              S3_erode
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0

/delete
  -name                      S3_dilate

/examine
  -input                     S3_erode
  -item                      geometry

!! discard empty slice at start and end

/bounding_box_cut
  -input                     S3_erode
  -output                    S3_dist
  -z_only                    true
  -border                    0 0 0

/delete
  -name                      S3_erode

!! write out distal bone mask and contour

/write_v020
  -name                      S3_dist
  -filename                  "dst_file
  -compress_type             bin
  -version_020               true

/togobj_from_aim
  -input                     S3_dist
  -gobj_filename             "dst_gobj
  -min_elements              0
  -max_elements              0
  -curvature_smooth          1

!!============================================
!! STEP 4.2: Proximal bone
!!============================================

/read
  -name                      S3_seg
  -filename                  "prxseg_file

/gobj_to_aim
  -gobj_filename             "ipl_gobj0
  -output                    S3_gobj
  -peel_iter                 0

/set_value
  -input                     S3_gobj
  -value_object              0
  -value_background          0

/concat
  -input1                    S3_gobj
  -input2                    S3_seg
  -output                    S3_tmp
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/rename
  -old_name                  S3_tmp
  -new_name                  S3_seg

!! add peeled auto mask from previous steps to fill most of the bg

/gobj_to_aim
  -gobj_filename             "prxmask_gobj
  -output                    S3_mask
  -peel_iter                 "ipl_misc1_5

/add_aims
  -input1                    S3_mask
  -input2                    S3_seg
  -output                    S3_segmask

/rename
  -old_name                  S3_segmask
  -new_name                  S3_seg

/delete
  -name                      S3_mask

/bounding_box_cut
  -input                     S3_seg
  -output                    S3_box
  -z_only                    false
  -border                    0 0 "ipl_misc1_2

!! add back full z volume

/concat
  -input1                    S3_box
  -input2                    S3_gobj
  -output                    S3_cl
  -common_region_only        false
  -add_not_overlay           true
  -make_edge                 false
  -shift_ofin2               0 0 0
  -turnangle                 0.000000
  -turnpoint_global          -1 -1

/delete
  -name                      S3_gobj

!! border in z put into offset then, will be mirrored later

/offset_add
  -input                     S3_cl
  -add_offset                0 0 "ipl_misc1_2

!! mirror out slices that will be stolen in gauss

/fill_offset_duplicate
  -input                     S3_cl

/rename
  -old_name                  S3_cl
  -new_name                  S3_seg

!! dilate bone to close off holes in the cortex

/dilation
  -input                     S3_seg
  -output                    S3_dilate
  -dilate_distance           "ipl_misc1_2
  -continuous_at_boundary    0 0 1
  -use_previous_margin       false
  -metric                    101

!! invert the image so the bone is black, background is white

/set_value
  -input                     S3_dilate
  -value_object              0
  -value_background          127

!! extract the region around the bone (gets rid of bone interior)

/cl_ow_rank_extract
  -input_output              S3_dilate
  -first_rank                1
  -last_rank                 1
  -connect_boundary          false
  -value_in_range            127
  -topology                  6

!! invert the image back to normal

/set_value
  -input                     S3_dilate
  -value_object              0
  -value_background          127

!! back-erode bone to original size

/erosion
  -input                     S3_dilate
  -output                    S3_erode
  -erode_distance            "ipl_misc1_2
  -use_previous_margin       true
  -metric                    101

/gobj_maskaimpeel_ow
  -input_output              S3_erode
  -gobj_filename             "ipl_gobj0
  -peel_iter                 0

/delete
  -name                      S3_dilate

/examine
  -input                     S3_erode
  -item                      geometry

!! discard empty slice at start and end

/bounding_box_cut
  -input                     S3_erode
  -output                    S3_prox
  -z_only                    true
  -border                    0 0 0

/delete
  -name                      S3_erode

!! write out proximal bone mask

/write_v020
  -name                      S3_prox
  -filename                  "prx_file
  -compress_type             bin
  -version_020               true

!! write out composite mask

/add_aims
  -input1                    S3_dist
  -input2                    S3_prox
  -output                    S3_joint

/write_v020
  -name                      S3_joint
  -filename                  "joint_file
  -compress_type             bin
  -version_020               true

!! convert masks to contours

/togobj_from_aim
  -input                     S3_joint
  -gobj_filename             "joint_gobj
  -min_elements              0
  -max_elements              0
  -curvature_smooth          1

/togobj_from_aim
  -input                     S3_prox
  -gobj_filename             "prx_gobj
  -min_elements              0
  -max_elements              0
  -curvature_smooth          1

!! Make colored version of joint_file

/set_value
  -input                     S3_dist
  -value_object              50
  -value_background          0

/set_value
  -input                     S3_prox
  -value_object              80
  -value_background          0

/add_aims
  -input1                    S3_dist
  -input2                    S3_prox
  -output                    S3_joint

/write_v020
  -name                      S3_joint
  -filename                  "col_joint_file
  -compress_type             bin
  -version_020               true



..
$ TERMINATE:
$ EXIT
