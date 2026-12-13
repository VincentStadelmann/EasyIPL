$ say == "write sys$output "
$
$ say "=========================================================="
$ say "!!  EZV6_UTKA_ROIS_FILENAMES.COM   "
$ say "=========================================================="
$
$ if ("''location'" .eqs. "") then goto terminate
$ if ("''filename'" .eqs. "") then goto terminate
$
$	ROOT_FNAME = F$STRING(F$EXTRACT(1,7,FILENAME))
$   SH SYM ROOT_FNAME
$
$!-------------------------------------------------------------
$! AIMs
$!-------------------------------------------------------------
$   BONE_FILENAME     :==  'LOCATION''FILENAME'_BONE.AIM
$
$!-------------------------------------------------------------
$! Masks and matching GOBJs
$!-------------------------------------------------------------
$! Bone outer shape
$   BONE_MASK         :==  'LOCATION''FILENAME'_BONE_MASK.AIM
$   BONE_GOBJ         :==  'LOCATION''FILENAME'_BONE.GOBJ
$
$! Soft tissues
$   SOFT_MASK         :==  'LOCATION''FILENAME'_SOFT_MASK.AIM
$   SOFT_GOBJ         :==  'LOCATION''FILENAME'_SOFT.GOBJ
$
$! Min & Max cortical thickness masks
$   CORT_MAX_MASK     :==  'LOCATION''FILENAME'_CORT_MAX_MASK.AIM  
$   CORT_MAX_GOBJ     :==  'LOCATION''FILENAME'_CORT_MAX.GOBJ  
$   CORT_MIN_MASK     :==  'LOCATION''FILENAME'_CORT_MIN_MASK.AIM  
$   CORT_MIN_GOBJ     :==  'LOCATION''FILENAME'_CORT_MIN.GOBJ  
$
$! Cortical and trabecular masks
$   CORT_MASK         :==  'LOCATION''FILENAME'_CORT_MASK.AIM  
$   CORT_GOBJ         :==  'LOCATION''FILENAME'_CORT.GOBJ  
$   TRAB_MASK         :==  'LOCATION''FILENAME'_TRAB_MASK.AIM  
$   TRAB_GOBJ         :==  'LOCATION''FILENAME'_TRAB.GOBJ  
$
$! Surfaces
$   BONE_SURF_MASK    :==  'LOCATION''FILENAME'_BONE_SURF_MASK.AIM
$   BONE_SURF_GOBJ    :==  'LOCATION''FILENAME'_BONE_SURF.GOBJ
$   COND_SURF_MASK    :==  'LOCATION''FILENAME'_COND_SURF_MASK.AIM
$   COND_SURF_GOBJ    :==  'LOCATION''FILENAME'_COND_SURF.GOBJ
$   CART_SURF_MASK    :==  'LOCATION''FILENAME'_CART_SURF_MASK.AIM                
$   CART_SURF_GOBJ    :==  'LOCATION''FILENAME'_CART_SURF.GOBJ 
$
$
$   SEG_MASK          :==  'LOCATION''FILENAME'_SEGM.AIM
$   CART_MASK         :==  'LOCATION''FILENAME'_CM.AIM
$   JOINT_MASK        :==  'LOCATION''FILENAME'_JS.AIM ! JOINT SPACE
$   TMP_MASK          :==  'LOCATION''FILENAME'_TM.AIM
$   ROI_MASK          :==  'LOCATION''FILENAME'_ROI.AIM  
$   DEFECT_MASK       :==  'LOCATION''FILENAME'_DEF.AIM
$   BONE_SURF_X       :==  'LOCATION''FILENAME'_BSMX.AIM ! Extruded bone surface
$   BONE_COND_MASK	  :==  'LOCATION''FILENAME'_BCOND.AIM
$	BONE_DEF_MASK	  :==  'LOCATION''FILENAME'_BDEF.AIM
$	BONE_CART_MASK	  :==  'LOCATION''FILENAME'_BCART.AIM
$   CORT_COND_MASK	  :==  'LOCATION''FILENAME'_CTCOND.AIM
$	CORT_DEF_MASK	  :==  'LOCATION''FILENAME'_CTDEF.AIM
$	CORT_CART_MASK	  :==  'LOCATION''FILENAME'_CTCART.AIM
$   TRAB_COND_MASK	  :==  'LOCATION''FILENAME'_TBCOND.AIM
$	TRAB_DEF_MASK	  :==  'LOCATION''FILENAME'_TBDEF.AIM
$	TRAB_CART_MASK	  :==  'LOCATION''FILENAME'_TBCART.AIM
$
$!-------------------------------------------------------------
$! GOBJs:
$!-------------------------------------------------------------
$   ORG_GOBJ          :==  'LOCATION''FILENAME'.GOBJ
$   TMP_GOBJ          :==  'LOCATION''FILENAME'_TMP.GOBJ
$   SEG_GOBJ          :==  'LOCATION''FILENAME'_SEGM.GOBJ
$   BSM_GOBJ          :==  'LOCATION''FILENAME'_BSM.GOBJ
$   BSM_GOBJ          :==  'LOCATION''FILENAME'_BSM.GOBJ
$   YROI_GOBJ      	  :==  'LOCATION''FILENAME'_YROI.GOBJ
$   ROI_GOBJ      	  :==  'LOCATION''FILENAME'_ROI.GOBJ
$   ROT_GOBJ      	  :==  'LOCATION''FILENAME'_ROT.GOBJ
$   JOINT_GOBJ        :==  'LOCATION''FILENAME'_JS.GOBJ ! JOINT SPACE
$   DEFECT_GOBJ       :==  'LOCATION''FILENAME'_DEFECT.GOBJ
$   DEFECT_PROJ_GOBJ  :==  'LOCATION''FILENAME'_DEFECT_PROJ.GOBJ
$   BONE_SURF_X_GOBJ  :==  'LOCATION''FILENAME'_BSMX.GOBJ ! Extruded bone surface
$   BONE_COND_GOBJ	  :==  'LOCATION''FILENAME'_BONE_COND.GOBJ
$	BONE_CART_GOBJ	  :==  'LOCATION''FILENAME'_BONE_CART.GOBJ
$	BONE_DEF_GOBJ	  :==  'LOCATION''FILENAME'_BONE_DEF.GOBJ
$   CART_GOBJ         :==  'LOCATION''FILENAME'_CART.GOBJ
$   CART_PROJ_GOBJ    :==  'LOCATION''FILENAME'_CART_PROJ.GOBJ
$   CORT_COND_GOBJ	  :==  'LOCATION''FILENAME'_CORT_COND.GOBJ
$   CORT_CART_GOBJ    :==  'LOCATION''FILENAME'_CORT_CART.GOBJ  !
$   CORT_DEF_GOBJ     :==  'LOCATION''FILENAME'_CORT_DEF.GOBJ  !
$   TRAB_COND_GOBJ	  :==  'LOCATION''FILENAME'_TRAB_COND.GOBJ
$   TRAB_CART_GOBJ    :==  'LOCATION''FILENAME'_TRAB_CART.GOBJ  !
$   TRAB_DEF_GOBJ     :==  'LOCATION''FILENAME'_TRAB_DEF.GOBJ  !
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
