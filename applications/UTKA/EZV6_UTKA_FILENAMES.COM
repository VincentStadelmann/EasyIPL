$ say == "write sys$output "
$
$ say "=========================================================="
$ say "!!  EZV6_UTKA_FILENAMES.COM   "
$ say "=========================================================="
$
$ if ("''location'" .eqs. "") then goto terminate
$ if ("''filename'" .eqs. "") then goto terminate
$
$	ROOT_FNAME = F$STRING(F$EXTRACT(1,7,FILENAME))
$   SH SYM ROOT_FNAME
$
$!-------------------------------------------------------------
$! Helpers
$!-------------------------------------------------------------
$! Data logger 
$   PROCESSING_LOG    :=='LOCATION'PROCESSING_LOG.TXT
$
$!-------------------------------------------------------------
$! Main images
$!-------------------------------------------------------------
$! Original images
$   ISQ_FILENAME      :==  'LOCATION''FILENAME'.ISQ
$   AIM_FILENAME      :==  'LOCATION''FILENAME'.AIM
$   SEG_FILENAME      :==  'LOCATION''FILENAME'_SEG.AIM
$   TMP_FILENAME      :==  'LOCATION''FILENAME'_TMP.AIM
$
$! Init
$   INIT_GOBJ         :==  'LOCATION''FILENAME'_INIT.GOBJ
$   SPECIMEN_GOBJ     :==  'LOCATION''FILENAME'.GOBJ
$   TIF_FILENAME      :==  'LOCATION''FILENAME'.TIF
$   PRESET_FILENAME   :==  UU:3D_PRESETS_UTKA_SEG.DAT
$
$! Rotated images (if original was not flat in holder)
$	ROT_FNAME = "R" + ROOT_FNAME ! REPLACE FIRST LETTER BY "R"
$	ROT_ISQ_FILENAME        :== 'LOCATION''ROT_FNAME'.ISQ
$	ROT_AIM_FILENAME        :== 'LOCATION''ROT_FNAME'.AIM
$
$! Aligned images
$   ALIGNED_FNAME =  "A" + ROOT_FNAME ! REPLACE FIRST LETTER BY "A"
$   ALIGNED_ISQ_FILENAME    :==  'LOCATION''ALIGNED_FNAME'.ISQ
$   ALIGNED_AIM_FILENAME    :==  'LOCATION''ALIGNED_FNAME'.AIM
$   ALIGNED_SEG_FILENAME    :==  'LOCATION''ALIGNED_FNAME'_SEG.AIM
$   ALIGNED_TIF_FILENAME    :==  'LOCATION''ALIGNED_FNAME'_ALN.TIF
$   ALIGNED_PRESET_FILENAME :==  UU:3D_PRESETS_UTKA_ALN.DAT
$
$! Xray images (2D)
$   XRAY_FNAME =  "X" + ROOT_FNAME ! REPLACE FIRST LETTER BY "X"
$   XRAY_ISQ_FILENAME       :==  'LOCATION''XRAY_FNAME'.ISQ
$   XRAY_AIM_FILENAME       :==  'LOCATION''XRAY_FNAME'.AIM
$   XRAY_ROI_FILENAME       :==  'LOCATION''XRAY_FNAME'_ROI.AIM
$   XRAY_GOBJ               :==  'LOCATION''XRAY_FNAME'.GOBJ
$
$! Projection of x-ray gobj
$   XPROJ_ROI_GOBJ          :==  'LOCATION''ALIGNED_FNAME'_XROI.GOBJ
$   XPROJ_ROI_FILENAME      :==  'LOCATION''ALIGNED_FNAME'_XROI.AIM
$   YPROJ_ROI_FILENAME      :==  'LOCATION''ALIGNED_FNAME'_YROI.AIM
$
$   YPROJ_ROI_FILENAME      :==  'LOCATION''ALIGNED_FNAME'_YROI.AIM
$   YPROJ_ROI_FILENAME      :==  'LOCATION''ALIGNED_FNAME'_YROI.AIM
$
$! Flipped images
$	Y_FNAME = "Y" + ROOT_FNAME ! REPLACE FIRST LETTER BY "Y"
$   Y_ISQ_FILENAME          :==  'LOCATION''Y_FNAME'.ISQ
$   Y_AIM_FILENAME          :==  'LOCATION''Y_FNAME'.AIM
$   Y_ORG_GOBJ              :==  'LOCATION''Y_FNAME'.GOBJ
$   Y_SEG_FILENAME          :==  'LOCATION''Y_FNAME'_SEG.AIM
$   Y_BONE_FILENAME         :==  'LOCATION''Y_FNAME'_BONE.AIM
$   Y_ROI_FILENAME          :==  'LOCATION''Y_FNAME'_SIDE.AIM
$   Y_ROI_GOBJ              :==  'LOCATION''Y_FNAME'_SIDE.GOBJ
$   Y_ROI_VIS_FILENAME      :==  'LOCATION''FILENAME'_VIS_SIDE.AIM
$   Y_ROI_TIF_FILENAME      :==  'LOCATION''FILENAME'_VIS_SIDE.TIF
$
$!-------------------------------------------------------------
$! Transformation matrices
$!-------------------------------------------------------------
$   ROTATION_TMAT      :==  'LOCATION''FILENAME'_ROT.TMAT ! ROTATE
$   ALIGN_TMAT         :==  'LOCATION''FILENAME'_ALN.TMAT ! ALIGN
$   FLIP_XY_TMAT       :==  'LOCATION''FILENAME'_FLIPXY.TMAT
$   REG_TMAT           :==  'LOCATION''FILENAME'_REG.TMAT
$   REGVERIF_FILENAME  :==  'LOCATION''FILENAME'_RV.AIM
$
$!-------------------------------------------------------------
$! Filenames printout
$!-------------------------------------------------------------
$ if (P1 .eqs. "T")
$   then 
$     sh sym *_filename
$     sh sym *_gobj
$     sh sym *_tmat
$ endif
$
$ say "!! EZV6_UTKA_FILENAMES.COM: completed"
$ say "=========================================================="
$ exit
$
$ terminate:
$ say "!! ERROR: filename or location undefined. "
$ exit
