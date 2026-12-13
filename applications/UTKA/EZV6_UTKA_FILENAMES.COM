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
$   DRAFT_GOBJ        :==  'LOCATION''FILENAME'_DRAFT.GOBJ
$   SCALE_FILENAME    :==  'LOCATION''FILENAME'_SCALE.AIM
$   MASK_FILENAME     :==  'LOCATION''FILENAME'_MASK.AIM
$   MASK_GOBJ         :==  'LOCATION''FILENAME'_MASK.GOBJ
$   ORG_GOBJ          :==  'LOCATION''FILENAME'.GOBJ
$   TIF_FILENAME      :==  'LOCATION''FILENAME'.TIF
$   PRESET_FILENAME   :==  UU:3D_PRESET_UTKA_SEG.DAT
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
$   Y_ROI_VIS_FILENAME      :==  'LOCATION''Y_FNAME'_VIS_SIDE.AIM
$   Y_ROI_TIF_FILENAME      :==  'LOCATION''Y_FNAME'_VIS_SIDE.TIF
$   PRESET_ROI1_FILENAME    :==  UU:3D_PRESET_UTKA_ROI1.DAT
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
$! Results and templates
$!-------------------------------------------------------------
$   TEMPLATE_FILENAME    :==  UU:UCT_3D_LIST__EPIC_MORPHO.TXT
$   MU_SCALING_TEMPLATE  :==  UU:UCT_3D_LIST__MU_SCALING.TXT
$   REG_CORR_TEMPLATE    :==  UU:UCT_3D_LIST_REG_CORR.TXT
$   RESULTS_FILENAME     :==  'PROJ_DIR'UCT_LIST_3DLOG_TKA_MORPHO.TXT
$   MU_SCALING_FILENAME  :==  'PROJ_DIR'EPIC_MU_SCALING.TXT
$   REG_CORR_FILENAME    :==  'PROJ_DIR'EPIC_REG_CORR.TXT
$   GOBJS_EXIST_FILENAME :==  'PROJ_DIR'GOBJS_EXIST.TXT
$
$!-------------------------------------------------------------
$! Visualizations 3D images
$!-------------------------------------------------------------
$   PRESET0_FILENAME  :==  UU:3D_PRESETS_TKA_SEG.DAT
$   PRESET1_FILENAME  :==  UU:3D_PRESETS_TKA_VIS1.DAT
$   PRESET2_FILENAME  :==  UU:3D_PRESETS_TKA_VIS2.DAT
$   PRESET3_FILENAME  :==  UU:3D_PRESETS_TKA_VIS3.DAT
$   PRESET4_FILENAME  :==  UU:3D_PRESETS_TKA_VIS4.DAT
$   PRESET5_FILENAME  :==  UU:3D_PRESETS_TKA_VIS5.DAT
$   PRESET6_FILENAME  :==  UU:3D_PRESETS_TKA_VIS6.DAT
$   PRESET7_FILENAME  :==  UU:3D_PRESETS_TKA_VIS6.DAT
$
$   VIS1_FILENAME     :==  'LOCATION''FILENAME'_V1_ROI.AIM
$	VIS2_FILENAME     :==  'LOCATION''FILENAME'_V2_ROIS.AIM
$   VIS3_FILENAME     :==  'LOCATION''FILENAME'_V3_DEFS.AIM
$   VIS4_FILENAME     :==  'LOCATION''FILENAME'_V4_ROIS.AIM
$   VIS5_FILENAME     :==  'LOCATION''FILENAME'_V5_CART_DT.AIM
$   VIS6_FILENAME     :==  'LOCATION''FILENAME'_V6_EPICDT.AIM
$   VIS7_FILENAME     :==  'LOCATION''FILENAME'_V7_EPICX.AIM
$
$
$   TIF0_FILENAME     :==  'LOCATION''FILENAME'_SEG.TIF
$   TIF1_FILENAME     :==  'LOCATION''FILENAME'_V1_ROI.TIF
$   TIF2_FILENAME     :==  'LOCATION''FILENAME'_V2_ROIS.TIF
$   TIF3_FILENAME     :==  'LOCATION''FILENAME'_V3_DEFS.TIF
$   TIF4_FILENAME     :==  'LOCATION''FILENAME'_V4_ROIS.TIF
$   TIF5_FILENAME     :==  'LOCATION''FILENAME'_V5_ROIDT.TIF
$   TIF6_FILENAME     :==  'LOCATION''FILENAME'_V6_EPIC.TIF
$   TIF7_FILENAME     :==  'LOCATION''FILENAME'_V7_EPICX.TIF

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
