$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_TKA_MORPHO.COM
$ say " 
$ say " COPYRIGHTS:
$ say "  Written by: Vincent Stadelmann 2018.10.20
$ say "  Copyright (c) 2021 Vincent Stadelmann
$ say "  Do not duplicate or distribute without written permission by author.
$ say " 
$ say " VERSION HISTORY:
$ say "!!   2018.02.28 V. Stadelmann       "
$ say "!!   2018.03.08        "
$ say "!!   2019.03.20 EZ format        "
$ say "!!   2021.08.05 M/L auto analyze        "
$ say "!!   2022.06.23 finalize M/L auto analyze "
$ say " 
$ say " DESCRIPTION:
$ say "   Morpho analysis on all ROIs and export"
$ say "
$ say " PARAMETERS:
$ say "
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 	  ==  f$parse(ipl_isq,,,"name")
$   location      ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Filenames
$   show_filenames :== false
$   @ue:ezv6_tka_filenames.com
$
$! Remove spaces in parameters
$   ipl_misc1_0 = f$edit(ipl_misc1_0, "trim,collapse") 
$   call get_list_length n_sides 'ipl_misc1_0'
$   sh sym n_sides
$
$! Get aim headers (sample name) for exports
$   @ez:get_aim_header.com		'aim_filename' aim
$!
$   if (ipl_misc1_1 .eqs "T") then goto visualize
$
$ goto next
$ next:
$ say "-------------------------------------------------------------"
$ say "STEP 0:  Bone morpho below condyle, cartilage, defect" 
$ say "-------------------------------------------------------------"
$
$!  For each ROI check if gobj exist. 
$!  Yes: compute morpho within Gobj. 
$!  No: just init entry. No morpho
$
$!  loop for side (M/L)
$    j = 0
$    j_loop0:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute bone below condyle, side ''side_j'"
$      roi :== bone_cond_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it bone_cond_gobj_j 'bone_cond_gobj' 'side_j' 
$      call suffix_it bone_cond_dt_j 'bone_cond_dt' 'side_j' 
$      call suffix_it bone_cond_histo_j 'bone_cond_histo' 'side_j' 
$      show symbol bone_cond*_j
$
$      gobj__exists = f$search(bone_cond_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'bone_cond_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'bone_cond_dt_j' 'bone_cond_histo_j' 'bone_cond_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute bone below cartilage, side ''side_j'"
$      roi :== bone_cart_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it bone_cart_gobj_j 'bone_cart_gobj' 'side_j' 
$      call suffix_it bone_cart_dt_j 'bone_cart_dt' 'side_j' 
$      call suffix_it bone_cart_histo_j 'bone_cart_dt' 'side_j' 
$      show symbol bone_cart*_j
$
$      gobj__exists = f$search(bone_cart_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'bone_cart_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'bone_cart_dt_j' 'bone_cart_histo_j' 'bone_cart_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute bone below defect, side ''side_j'"
$      roi :== bone_def_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it bone_def_gobj_j 'bone_def_gobj' 'side_j' 
$      call suffix_it bone_def_dt_j 'bone_def_dt' 'side_j' 
$      call suffix_it bone_def_histo_j 'bone_def_histo' 'side_j' 
$      show symbol bone_def*_j
$
$      gobj__exists = f$search(bone_def_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'bone_def_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'bone_def_dt_j' 'bone_def_histo_j' 'bone_def_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop0 ! repeat step0 for other side
$ 
$  !goto completed
$
$ say "-------------------------------------------------------------"
$ say "STEP 1:  Cortical bone morpho (thickness and density)" 
$ say "-------------------------------------------------------------"
$
$!  loop for side (M/L)
$    j = 0
$    j_loop1:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute cortical bone below condyle, side ''side_j'"
$      roi :== ct_cond_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it cort_cond_gobj_j 'cort_cond_gobj' 'side_j' 
$      call suffix_it cort_cond_dt_j 'cort_cond_dt' 'side_j' 
$      call suffix_it cort_cond_histo_j 'cort_cond_histo' 'side_j' 
$      show symbol cort_cond*_j
$
$      gobj__exists = f$search(cort_cond_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'cort_cond_gobj_j'
$          @ez:compute_dt_th.com		'cort_mask' 'cort_cond_dt_j' 'cort_cond_histo_j' 'cort_cond_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute cortical bone below cartilage, side ''side_j'"
$      roi :== ct_cart_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it cort_cart_gobj_j 'cort_cart_gobj' 'side_j' 
$      call suffix_it cort_cart_dt_j 'cort_cart_dt' 'side_j' 
$      call suffix_it cort_cart_histo_j 'cort_cart_histo' 'side_j' 
$      show symbol cort_cond*_j
$      
$      gobj__exists = f$search(cort_cart_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'cort_cart_gobj_j'
$          @ez:compute_dt_th.com		'cort_mask' 'cort_cart_dt_j' 'cort_cart_histo_j' 'cort_cart_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute cortical bone below defect, side ''side_j'"
$      roi :== ct_def_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it cort_def_gobj_j 'cort_def_gobj' 'side_j' 
$      call suffix_it cort_def_dt_j 'cort_def_dt' 'side_j' 
$      call suffix_it cort_def_histo_j 'cort_def_histo' 'side_j' 
$      show symbol cort_def*_j
$      
$      gobj__exists = f$search(cort_def_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'cort_def_gobj_j'
$          @ez:compute_dt_th.com		'cort_mask' 'cort_def_dt_j' 'cort_def_histo_j' 'cort_def_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop1 ! repeat step1 for other side
$ 
$
$ say "-------------------------------------------------------------"
$ say "STEP 2:  Trab bone morpho"
$ say "-------------------------------------------------------------"
$
$
$!  loop for side (M/L)
$    j = 0
$    j_loop2:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute trab bone below condyle, side ''side_j'"
$      roi :== tb_cond_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it trab_cond_gobj_j 'trab_cond_gobj' 'side_j' 
$      call suffix_it trab_cond_dt_j 'trab_cond_dt' 'side_j' 
$      call suffix_it trab_cond_histo_j 'trab_cond_histo' 'side_j' 
$      show symbol trab_*_j
$    
$      gobj__exists = f$search(trab_cond_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'trab_cond_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'trab_cond_dt_j' 'trab_cond_histo_j' 'trab_cond_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute trab bone below cartilage, side ''side_j'"
$      roi :== tb_cart_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it trab_cart_gobj_j 'trab_cart_gobj' 'side_j' 
$      call suffix_it trab_cart_dt_j 'trab_cart_dt' 'side_j' 
$      call suffix_it trab_cart_histo_j 'trab_cart_histo' 'side_j' 
$      show symbol trab_cart*_j
$    
$      gobj__exists = f$search(trab_cart_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'trab_cart_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'trab_cart_dt_j' 'trab_cart_histo_j' 'trab_cart_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$      say "!! Compute trab bone under defect, side ''side_j'"
$      roi :== tb_def_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it trab_def_gobj_j 'trab_def_gobj' 'side_j' 
$      call suffix_it trab_def_dt_j 'trab_def_dt' 'side_j' 
$      call suffix_it trab_def_histo_j 'trab_def_histo' 'side_j' 
$      show symbol trab_def*_j
$    
$      gobj__exists = f$search(trab_def_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'seg_filename' 'trab_def_gobj_j'
$          @ez:compute_dt_th.com		'seg_filename' 'trab_def_dt_j' 'trab_def_histo_j' 'trab_def_gobj_j' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop2 ! repeat step2 for other side
$ 
$
$ say "-------------------------------------------------------------"
$ say " STEP 3:  ROI surface & morpho"
$ say "-------------------------------------------------------------"
$
$  step3:
$
$!  loop for side (M/L)
$    j = 0
$    j_loop3:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute volume and surface of condyle, side ''side_j'"
$      roi :== condyle_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it roi_gobj_j 'roi_gobj' 'side_j' 
$      call suffix_it roi_mask_j 'roi_mask' 'side_j' 
$      call suffix_it roi_dt_j 'roi_dt' 'side_j' 
$      call suffix_it roi_histo_j 'roi_histo' 'side_j' 
$      call suffix_it surf_mask_j 'surf_mask' 'side_j' 
$      show symbol roi_*_j
$      sh symbol surf_mask_j
$
$      gobj__exists = f$search(roi_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$          @ez:compute_bone.com		    'aim_filename' 'roi_mask_j' 'roi_gobj_j'
$          @ez:compute_dt_th.com		'roi_mask_j' 'roi_dt_j' 'roi_histo_j' 'roi_gobj_j' 
$          @ez:get_tri_svth.com	        'surf_mask_j' condyle 1,1,1 
$          icalc 'condyle__surf' / 2
$          surface == icalc_out
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          surface == "-"
$          @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop3 ! repeat step3 for other side
$
$  !goto completed
$
$!-------------------------------------------------------------
$! STEP 4:  Cartilage surface & morpho
$!-------------------------------------------------------------
$
$  step4:
$
$!  loop for side (M/L)
$    j = 0
$    j_loop4:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute volume and morpho of cartilage, side ''side_j'"
$      roi :== cartilage_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it cart_gobj_j 'cart_gobj' 'side_j' 
$      call suffix_it cart_mask_j 'cart_mask' 'side_j' 
$      call suffix_it cart_dt_j 'cart_dt' 'side_j' 
$      call suffix_it cart_histo_j 'cart_histo' 'side_j' 
$      call suffix_it cart_dt_histo_j 'cart_dt_histo' 'side_j' 
$      call suffix_it cart_surf_mask_j 'cart_surf_mask' 'side_j' 
$      show symbol cart_*_j
$      sh symbol cart_surf_mask_j
$
$      gobj__exists = f$search(cart_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$           @ez:compute_bone.com		'aim_filename' 'cart_mask_j' 'cart_gobj_j'
$           @ez:compute_dt_th.com		'cart_mask_j' 'cart_dt_j' 'cart_histo_j' 'cart_gobj_j' 
$           @ez:get_tri_svth.com	    'cart_surf_mask_j' cart 1,1,1 
$           icalc 'cart__surf' / 2
$           surface == icalc_out
$           @ez:export_results.com	    'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$
$           ! cart thickness histogram
$           @ez:histogram.com		     'cart_dt_j' 'cart_dt_histo_j' 'cart_gobj_j' 1 0,200,50 7 ! in mm units
$           copy/log 'cart_dt_histo_j' 'histo_dir''aim__samp_namet'_cart_dt_'side_j'.histo
$           copy/log 'cart_dt_histo_j' 'histo_dir''aim__samp_no'_cart_dt_'side_j'.histo
$        else
$           @ez:init_db_entry.com	    'aim_filename' 
$           @ez:init_db_entry.com	    'seg_filename' 
$           surface == "-"
$           @ez:export_results.com		'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop4 ! repeat step4 for other side
$
$!-------------------------------------------------------------
$! STEP 5:  Defect surface
$!-------------------------------------------------------------
$
$  step5:
$
$!  loop for side (M/L)
$    j = 0
$    j_loop5:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      say "!! Compute volume and surface of defect, side ''side_j'"
$      roi :== defect_'side_j'
$      show symbol roi
$
$      ! Define side-specific filenames
$      call suffix_it defect_mask_j 'defect_mask' 'side_j' 
$      call suffix_it defect_gobj_j 'defect_gobj' 'side_j' 
$      call suffix_it def_dt_j 'def_dt' 'side_j' 
$      call suffix_it def_histo_j 'def_histo' 'side_j' 
$      show symbol def_*_j
$      show symbol defect_*_j
$
$      gobj__exists = f$search(defect_gobj_j)
$      sh sym gobj__exists
$      if (gobj__exists .nes. "")
$        then 
$           @ez:compute_bone.com		'aim_filename' 'defect_mask_j' 'defect_gobj_j'
$           @ez:compute_dt_th.com		'defect_mask_j' 'def_dt_j' 'def_histo_j' 'defect_gobj_j' 
$           @ez:get_tri_svth.com	    'defect_mask_j' defect 1,1,1 
$           icalc 'defect__surf' / 2
$           surface == icalc_out
$           @ez:export_results.com	    'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$        else
$          say "!! No GOBJ found for ROI ''roi' !!"
$          @ez:init_db_entry.com	    'aim_filename' 
$          @ez:init_db_entry.com	    'seg_filename' 
$          surface == "-"
$          @ez:export_results.com	    'aim_filename' 'results_filename' 'template_filename' "roi,surface"
$      endif
$
$     if (j .lt. n_sides) then goto j_loop5 ! repeat step5 for other side
$! goto completed
$
$!-------------------------------------------------------------
$! STEP 6:  Visualize
$!-------------------------------------------------------------
$ 
$ visualize:
$
$ say "!! Produce 3D TIF files "
$    @ez:set_value.com			'bone_filename' 'tmp_filename' -1 0
$
$!   loop for side (M/L)
$    j = 0
$    j_loop6:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$      call suffix_it cart_dt_j 'cart_dt' 'side_j' 
$      cart_dt_j__exists = f$search(cart_dt_j)
$
$      if (cart_dt_j__exists .nes. "")
$        then
$          @ez:add_aims.com    		'tmp_filename' 'cart_dt_j' 'tmp_filename'
$      endif
$     if (j .lt. n_sides) then goto j_loop6 ! repeat step6 for other side
$
$     rename 'tmp_filename' 'vis5_filename'
$     uct_3d_batch 'preset5_filename' 'vis5_filename' 'tif5_filename'
$     copy/log 'tif5_filename' 'tif_dir''aim__samp_namet'_vis5.tif 
$
$!-------------------------------------------------------------
$! STEP 7:  Cleanup
$!-------------------------------------------------------------
$ 
$ !
$ !purge:
$   completed:
$   purge 'location' ! /log
$   purge 'tif_dir' ! /log
$!
$ say "  "
$ say "!! Results: ''results_filename'"
$ say "!! EZV6_EPIC_MORPHO.COM: completed"
$ say "=========================================================="
$ exit
$
$!-------------------------------------------------------------
$! SUBROUTINES
$!-------------------------------------------------------------
$
$!===========================
$ LIST_PRINTOUT: SUBROUTINE
$! usage:
$! 	call LIST_PRINTOUT 'list_symbol' 'print_file'
$!
$ if (p1 .eqs. "")  then exit
$ if (p2 .eqs. "")  then p2 := sys$scratch:list_printout_tmp.txt
$
$ call get_list_length __lp_length 'p1'
$ !sh sym __lp_length
$ if (__lp_length .gt. 0) 
$   then 
$     open/write lpoutfile 'p2'
$     __j = 0
$     lp_j_loop:
$       __el_j = f$element(__j,",",p1)
$       write/symbol lpoutfile __el_j
$       __j = __j + 1
$       if (__j .lt. __lp_length) then goto lp_j_loop
$     close lpoutfile
$     type 'p2'
$ endif
$ if (p2 .eqs. "")  then delete/log sys$scratch:list_printout_tmp.txt;*
$ endsubroutine
$!===========================
$ GET_LIST_LENGTH: SUBROUTINE
$! usage:
$! 	call get_list_length list_length_symbol "e1,e2,e3,..."
$! or
$! 	call get_list_length list_length_symbol 'list_symbol'
$!
$ if (p2 .eqs. "")  then len = 0
$ if (p2 .nes. "")  then len = f$length(p2)
$ if (p2 .eqs. ",") then len = 0
$
$ j = 0
$ if (len .gt. 0) 
$   then 
$     get_list_length_j_loop_start:
$       el_j = f$element(j,",","''p2'")
$       if ("''el_j'" .eqs. ",") then goto get_list_length_j_loop_exit 
$       j = j + 1
$       if (j .le. len) then goto get_list_length_j_loop_start
$ endif
$
$ get_list_length_j_loop_exit:
$  'p1' == j
$
$ endsubroutine
$!===========================
$ IS_IN_LIST: SUBROUTINE
$! usage:
$! 	call is_in_list 'item_symbol' 'list_symbol' 'boolean_out_symbol'
$!
$ if (p1 .eqs. "")  then __return = "FALSE"
$ if (p2 .eqs. "")  then __return = "FALSE"
$
$ __return = "FALSE"
$ call get_list_length __list_length 'p2'
$ if (__list_length .gt. 0) 
$   then 
$     __j = 0
$     is_in_list_j_loop_start:
$       __el_j = f$element(__j,",",p2)
$       if (p1 .eqs. __el_j) then __return = "TRUE" 
$       __j = __j + 1
$       if (__j .le. __list_length) then goto is_in_list_j_loop_start
$ endif
$
$ if (p3 .eqs. "") then write sys$output "''__return'"
$ if (p3 .nes. "") then 'p3' == __return
$
$ endsubroutine
$!===========================
$ LIST_REMOVE_DUPLICATE: SUBROUTINE
$! usage:
$! 	call list_remove_duplicate 'input_list_symbol' 'output_list_symbol'
$!
$ if (p1 .eqs. "") then exit
$ if (p2 .eqs. "") then p2 = p1
$
$ __return = ""
$ call get_list_length __l_length 'p1'
$ !sh sym __l_length
$ if (__l_length .gt. 0) 
$   then 
$     __el_0 = f$element(0,",",p1)
$     __return = __el_0
$     !sh sym __return
$     __j = 1
$     rmdupl_j_loop:
$       !sh sym __j
$       __el_j = f$element(__j,",",p1)
$       !sh sym __el_j
$  	    call is_in_list '__el_j' '__return' __test_j
$       !sh sym __test_j
$       if (__test_j .eqs. "FALSE") then __return = __return + ",''__el_j'"
$       !sh sym __return
$       __j = __j + 1
$       !sh sym __j
$       if (__j .lt. __l_length) then goto rmdupl_j_loop
$ endif
$
$ 'p2' == __return
$
$ endsubroutine
$!===========================
$ LIST_APPEND: SUBROUTINE
$! usage:
$! 	call list_append output_list_symbol 'item' 'input_list'
$ if (p1 .eqs. "") then exit
$ if (p2 .eqs. "") 
$   then 
$     __lap_return = ""
$     goto lap_end
$ endif
$
$ call get_list_length __lap_length 'p3'
$ !sh sym __lap_length
$ if (__lap_length .gt. 0) 
$   then 
$     __lap_return = p3 + ",''p2'"
$   else
$    __lap_return = p2
$ endif
$ !sh sym __lap_return
$
$ lap_end:
$ 'p1' == __lap_return
$ endsubroutine
$
$!===========================
$ SUFFIX_IT: SUBROUTINE
$! Usage:
$! 	call suffix_it output_name 'input_name' 'suffix'
$   if (p1 .eqs. "") then exit
$   if (p2 .eqs. "") then exit
$   if (p3 .eqs. "") then exit
$
$! Parse inputs
$   __sf_name =  f$parse(p2,,,"name")
$   __sf_loc  =  f$parse(p2,,,"device") + f$parse(p2,,,"directory")
$   __sf_type =  f$parse(p2,,,"type") 
$
$! Build name
$   __sf_return :== '__sf_loc''__sf_name'_'p3''__sf_type'
$   !sh sym __sf_*
$  
$ 'p1' == __sf_return
$ endsubroutine
$
$!===========================
