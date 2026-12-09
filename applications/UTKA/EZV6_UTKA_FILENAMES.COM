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
$   CYL_GOBJ          :==  'LOCATION''FILENAME'_CYL.GOBJ
$   SPECIMEN_GOBJ     :==  'LOCATION''FILENAME'.GOBJ
$   SPECIMEN_MASK     :==  'LOCATION''FILENAME'_MASK.AIM
$
$! Rotated images (if original was not flat in holder)
$	ROT_FNAME = "R" + ROOT_FNAME ! REPLACE FIRST LETTER BY "R"
$	ROT_AIM_FILENAME      :== 'LOCATION''ROT_FNAME'.AIM
$	ROT_ISQ_FILENAME      :== 'LOCATION''ROT_FNAME'.ISQ
$
$! Aligned images
$   ALIGNED_FNAME =  "A" + ROOT_FNAME ! REPLACE FIRST LETTER BY "A"
$   ALIGNED_AIM_FILENAME  :==  'LOCATION''ALIGNED_FNAME'.AIM
$   ALIGNED_ISQ_FILENAME  :==  'LOCATION''ALIGNED_FNAME'.ISQ
$
$! Xray images (2D)
$   XRAY_FNAME =  "X" + ROOT_FNAME ! REPLACE FIRST LETTER BY "X"
$   XRAY_AIM_FILENAME     :==  'LOCATION''XRAY_FNAME'.AIM
$   XRAY_ISQ_FILENAME     :==  'LOCATION''XRAY_FNAME'.ISQ
$   XRAY_ROI_FILENAME     :==  'LOCATION''XRAY_FNAME'_ROI.AIM
$   XRAY_ROI_GOBJ         :==  'LOCATION''XRAY_FNAME'_ROI.GOBJ
$
$! Projection
$   YPROJ_ROI_FILENAME    :==  'LOCATION''ALIGNED_FNAME'_YROI.AIM
$
$! Flipped images
$	Y_FNAME = "Y" + ROOT_FNAME ! REPLACE FIRST LETTER BY "Y"
$   Y_AIM_FILENAME        :==  'LOCATION''XRAY_FNAME'.AIM
$   Y_ISQ_FILENAME        :==  'LOCATION''XRAY_FNAME'.ISQ
$   Y_ROI_FILENAME        :==  'LOCATION''XRAY_FNAME'_ROI.AIM
$
$
$
$   BONE_FILENAME         :==  'LOCATION''Y_FNAME'_BONE.AIM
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
$! GOBJs:
$!-------------------------------------------------------------
$   ORG_GOBJ          :==  'LOCATION''FILENAME'.GOBJ
$   TMP_GOBJ          :==  'LOCATION''FILENAME'_TMP.GOBJ
$   SEG_GOBJ          :==  'LOCATION''FILENAME'_SEGM.GOBJ
$   BSM_GOBJ          :==  'LOCATION''FILENAME'_BSM.GOBJ
$   YROI_GOBJ      	  :==  'LOCATION''FILENAME'_YROI.GOBJ
$   ROI_GOBJ      	  :==  'LOCATION''FILENAME'_ROI.GOBJ
$   ROT_GOBJ      	  :==  'LOCATION''FILENAME'_ROT.GOBJ
$   SOFT_GOBJ         :==  'LOCATION''FILENAME'_SOFT.GOBJ
$   JOINT_GOBJ        :==  'LOCATION''FILENAME'_JS.GOBJ ! JOINT SPACE
$   SURF_GOBJ         :==  'LOCATION''FILENAME'_SURF.GOBJ
$   DEFECT_GOBJ       :==  'LOCATION''FILENAME'_DEFECT.GOBJ
$   DEFECT_PROJ_GOBJ  :==  'LOCATION''FILENAME'_DEFECT_PROJ.GOBJ
$   BONE_GOBJ         :==  'LOCATION''FILENAME'_BONE.GOBJ
$   BONE_SURF_GOBJ    :==  'LOCATION''FILENAME'_BONE_SURF.GOBJ
$   BONE_SURF_X_GOBJ  :==  'LOCATION''FILENAME'_BSMX.GOBJ ! Extruded bone surface
$   BONE_COND_GOBJ	  :==  'LOCATION''FILENAME'_BONE_COND.GOBJ
$	BONE_CART_GOBJ	  :==  'LOCATION''FILENAME'_BONE_CART.GOBJ
$	BONE_DEF_GOBJ	  :==  'LOCATION''FILENAME'_BONE_DEF.GOBJ
$   CART_GOBJ         :==  'LOCATION''FILENAME'_CART.GOBJ
$   CART_SURF_GOBJ    :==  'LOCATION''FILENAME'_CART_SURF.GOBJ 
$   CART_PROJ_GOBJ    :==  'LOCATION''FILENAME'_CART_PROJ.GOBJ
$   CORT_GOBJ         :==  'LOCATION''FILENAME'_CORT.GOBJ  !
$   CORT_MAX_GOBJ     :==  'LOCATION''FILENAME'_CORT_MAX.GOBJ  ! CORTICAL BONE
$   CORT_MIN_GOBJ     :==  'LOCATION''FILENAME'_CORT_MIN.GOBJ  !
$   CORT_COND_GOBJ	  :==  'LOCATION''FILENAME'_CORT_COND.GOBJ
$   CORT_CART_GOBJ    :==  'LOCATION''FILENAME'_CORT_CART.GOBJ  !
$   CORT_DEF_GOBJ     :==  'LOCATION''FILENAME'_CORT_DEF.GOBJ  !
$   TRAB_GOBJ         :==  'LOCATION''FILENAME'_TRAB.GOBJ  !
$   TRAB_COND_GOBJ	  :==  'LOCATION''FILENAME'_TRAB_COND.GOBJ
$   TRAB_CART_GOBJ    :==  'LOCATION''FILENAME'_TRAB_CART.GOBJ  !
$   TRAB_DEF_GOBJ     :==  'LOCATION''FILENAME'_TRAB_DEF.GOBJ  !
$
$!-------------------------------------------------------------
$! Masks (AIMs equivalent of GOBJs )
$!-------------------------------------------------------------
$   SEG_MASK          :==  'LOCATION''FILENAME'_SEGM.AIM
$   CART_MASK         :==  'LOCATION''FILENAME'_CM.AIM
$   SOFT_MASK         :==  'LOCATION''FILENAME'_SF.AIM
$   JOINT_MASK        :==  'LOCATION''FILENAME'_JS.AIM ! JOINT SPACE
$   TMP_MASK          :==  'LOCATION''FILENAME'_TM.AIM
$   SURF_MASK         :==  'LOCATION''FILENAME'_SM.AIM
$   CART_SURF_MASK    :==  'LOCATION''FILENAME'_CSM.AIM ! CONTINUOUS MASK: EVEN IF NO CARTILAGE, A LAYER IS KEPT.
$   ROI_MASK          :==  'LOCATION''FILENAME'_ROI.AIM  
$   DEFECT_MASK       :==  'LOCATION''FILENAME'_DEF.AIM
$   BONE_MASK         :==  'LOCATION''FILENAME'_BM.AIM
$   BONE_SURF         :==  'LOCATION''FILENAME'_BSM.AIM
$   BONE_SURF_X       :==  'LOCATION''FILENAME'_BSMX.AIM ! Extruded bone surface
$   BONE_COND_MASK	  :==  'LOCATION''FILENAME'_BCOND.AIM
$	BONE_DEF_MASK	  :==  'LOCATION''FILENAME'_BDEF.AIM
$	BONE_CART_MASK	  :==  'LOCATION''FILENAME'_BCART.AIM
$   CORT_MASK         :==  'LOCATION''FILENAME'_CT.AIM  ! CORTICAL BONE SEG
$   CORT_COND_MASK	  :==  'LOCATION''FILENAME'_CTCOND.AIM
$   CORT_MIN_MASK     :==  'LOCATION''FILENAME'_CTMIN.AIM  
$   CORT_MAX_MASK     :==  'LOCATION''FILENAME'_CTMAX.AIM  
$	CORT_DEF_MASK	  :==  'LOCATION''FILENAME'_CTDEF.AIM
$	CORT_CART_MASK	  :==  'LOCATION''FILENAME'_CTCART.AIM
$   TRAB_MASK         :==  'LOCATION''FILENAME'_TB.AIM  
$   TRAB_COND_MASK	  :==  'LOCATION''FILENAME'_TBCOND.AIM
$	TRAB_DEF_MASK	  :==  'LOCATION''FILENAME'_TBDEF.AIM
$	TRAB_CART_MASK	  :==  'LOCATION''FILENAME'_TBCART.AIM
$
$
$!-------------------------------------------------------------
$! Morpho & histo files
$!-------------------------------------------------------------
$   CART_DT           :==  'LOCATION''FILENAME'_DT_CART.AIM
$   ROI_DT            :==  'LOCATION''FILENAME'_DT_ROI.AIM
$   DEF_DT            :==  'LOCATION''FILENAME'_DT_DEF.AIM
$   DEF_DT            :==  'LOCATION''FILENAME'_DT_DEF.AIM
$   BONE_DT           :==  'LOCATION''FILENAME'_DT_BONE.AIM
$   BONE_DEF_DT       :==  'LOCATION''FILENAME'_DT_BONE_DEF.AIM
$   BONE_COND_DT       :==  'LOCATION''FILENAME'_DT_BONE_COND.AIM
$   BONE_CART_DT      :==  'LOCATION''FILENAME'_DT_BONE_CART.AIM
$
$   CORT_DT           :==  'LOCATION''FILENAME'_DT_CORT.AIM
$   CORT_DEF_DT       :==  'LOCATION''FILENAME'_DT_CORT_DEF.AIM
$   CORT_COND_DT       :==  'LOCATION''FILENAME'_DT_CORT_COND.AIM
$   CORT_CART_DT      :==  'LOCATION''FILENAME'_DT_CORT_CART.AIM
$
$   TRAB_DT            :==  'LOCATION''FILENAME'_DT_TRAB.AIM
$   TRAB_COND_DT       :==  'LOCATION''FILENAME'_DT_TRAB_COND.AIM
$   TRAB_DEF_DT       :==  'LOCATION''FILENAME'_DT_TRAB_DEF.AIM
$   TRAB_CART_DT      :==  'LOCATION''FILENAME'_DT_TRAB_CART.AIM
$
$   BONE_HISTO         :==  'LOCATION''FILENAME'_DT_BONE.TXT
$   BONE_DEF_HISTO     :==  'LOCATION''FILENAME'_DT_BONE_DEF.TXT
$   BONE_COND_HISTO     :==  'LOCATION''FILENAME'_DT_BONE_COND.TXT
$   BONE_CART_HISTO    :==  'LOCATION''FILENAME'_DT_BONE_CART.TXT
$
$   CORT_HISTO         :==  'LOCATION''FILENAME'_DT_CORT.TXT
$   CORT_DEF_HISTO     :==  'LOCATION''FILENAME'_DT_CORT_DEF.TXT
$   CORT_COND_HISTO     :==  'LOCATION''FILENAME'_DT_CORT_COND.TXT
$   CORT_CART_HISTO    :==  'LOCATION''FILENAME'_DT_CORT_CART.TXT
$
$   TRAB_HISTO         :==  'LOCATION''FILENAME'_DT_TRAB.TXT
$   TRAB_DEF_HISTO     :==  'LOCATION''FILENAME'_DT_TRAB_DEF.TXT
$   TRAB_COND_HISTO     :==  'LOCATION''FILENAME'_DT_TRAB_COND.TXT
$   TRAB_CART_HISTO    :==  'LOCATION''FILENAME'_DT_TRAB_CART.TXT
$
$   CART_HISTO         :==  'LOCATION''FILENAME'_HISTO_CART.TXT
$   CART_DT_HISTO      :==  'LOCATION''FILENAME'_HISTO_CART_DT.TXT
$   ROI_HISTO          :==  'LOCATION''FILENAME'_HISTO_ROI.TXT
$   DEF_HISTO          :==  'LOCATION''FILENAME'_HISTO_DEF.TXT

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
$   VIS1_FILENAME     :==  'LOCATION''FILENAME'_V1_ROI.AIM
$	VIS2_FILENAME     :==  'LOCATION''FILENAME'_V2_ROIS.AIM
$   VIS3_FILENAME     :==  'LOCATION''FILENAME'_V3_DEFS.AIM
$   VIS4_FILENAME     :==  'LOCATION''FILENAME'_V4_ROIS.AIM
$   VIS5_FILENAME     :==  'LOCATION''FILENAME'_V5_CART_DT.AIM
$   VIS6_FILENAME     :==  'LOCATION''FILENAME'_V6_EPICDT.AIM
$   VIS7_FILENAME     :==  'LOCATION''FILENAME'_V7_EPICX.AIM
$
$   PRESET_FILENAME   :==  UU:3D_PRESET_UTKA_INIT.DAT
$   PRESET0_FILENAME  :==  UU:3D_PRESETS_TKA_SEG.DAT
$   PRESET1_FILENAME  :==  UU:3D_PRESETS_TKA_VIS1.DAT
$   PRESET2_FILENAME  :==  UU:3D_PRESETS_TKA_VIS2.DAT
$   PRESET3_FILENAME  :==  UU:3D_PRESETS_TKA_VIS3.DAT
$   PRESET4_FILENAME  :==  UU:3D_PRESETS_TKA_VIS4.DAT
$   PRESET5_FILENAME  :==  UU:3D_PRESETS_TKA_VIS5.DAT
$   PRESET6_FILENAME  :==  UU:3D_PRESETS_TKA_VIS6.DAT
$   PRESET7_FILENAME  :==  UU:3D_PRESETS_TKA_VIS6.DAT
$
$   TIF_FILENAME      :==  'LOCATION''FILENAME'.TIF
$   TIF0_FILENAME     :==  'LOCATION''FILENAME'_SEG.TIF
$   TIF1_FILENAME     :==  'LOCATION''FILENAME'_V1_ROI.TIF
$   TIF2_FILENAME     :==  'LOCATION''FILENAME'_V2_ROIS.TIF
$   TIF3_FILENAME     :==  'LOCATION''FILENAME'_V3_DEFS.TIF
$   TIF4_FILENAME     :==  'LOCATION''FILENAME'_V4_ROIS.TIF
$   TIF5_FILENAME     :==  'LOCATION''FILENAME'_V5_ROIDT.TIF
$   TIF6_FILENAME     :==  'LOCATION''FILENAME'_V6_EPIC.TIF
$   TIF7_FILENAME     :==  'LOCATION''FILENAME'_V7_EPICX.TIF
$
$
$ if (P1 .eqs. "T")
$   then 
$     sh sym *_filename
$     sh sym *_gobj
$     sh sym *_mask
$     sh sym *_histo
$     sh sym *_dt
$ endif
$
$ say "!! EZV6_UTKA_FILENAMES.COM: completed"
$ say "=========================================================="
$ exit
$
$ terminate:
$ say "!! ERROR: filename or location undefined. "
$ exit
