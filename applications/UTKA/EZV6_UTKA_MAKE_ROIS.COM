$ @ez:init
$
$ say "******************************************************************************"            
$ say " EZV6_TKA_MAKE_ROIS.COM
$ say " 
$ say " COPYRIGHTS:
$ say "  Written by: Vincent Stadelmann 2018.10.20
$ say "  Copyright (c) 2021 Vincent Stadelmann
$ say "  Do not duplicate or distribute without written permission by author.
$ say " 
$ say " VERSION HISTORY:
$ say "     2018.02.27 V. Stadelmann       "
$ say "     2018.03.02 switch from cyl to x-ray ROI       "
$ say "     2018.03.21 seg bone, tb, ct masks and projs       "
$ say "     2018.04.10 refine cart mask (mask off with bone)       "
$ say "     2019.02.19 VS added joint space mask to refine cart mask     "
$ say "     2019.03.08 EZ format    "
$ say "     2019.07.08 Adapted for M&L analysis   "
$ say "     2022.06.20 move joint space creation into side-specific code"
$ say "     2022.06.20 added suffix_it subroutine"
$ say "     2023.04.03 added ROI gobj that had disappeared from previous update"
$ say "     2023.04.05 fixed typo in cart_proj. "
$ say " 
$ say " DESCRIPTION:
$ say "   Make bone and cartilage ROIs in Yspace
$ say "
$ say " PARAMETERS:
$ say "  ipl_misc1_0 : sides to analyze
$ say "  ipl_misc1_1 : cartilage open distance/nb_elements
$ say "  ipl_misc1_2 : cortical bone th_min/th_max
$ say "
$ say "******************************************************************************"            
$
$! Parse inputs
$   filename 		  ==  f$parse(ipl_isq,,,"name")
$   location 		  ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$
$! Filenames
$   show_filenames :== false
$   @ue:ezv6_tka_filenames.com
$
$! Remove spaces in parameters
$   ipl_misc1_0 = f$edit(ipl_misc1_0, "trim,collapse") 
$   ipl_misc1_1 = f$edit(ipl_misc1_1, "trim,collapse") 
$   ipl_misc1_2 = f$edit(ipl_misc1_2, "trim,collapse") 
$   ipl_misc1_3 = f$edit(ipl_misc1_3, "trim,collapse") 
$
$say "!-------------------------------------------------------------"
$say "! STEP 0: compute parameters"
$say "!-------------------------------------------------------------"
$
$! Retrieve parameters from GUI
$   cart_op_dist = f$element(0,",",ipl_misc1_1) ! cartilage open distance
$   cart_op_pc   = f$element(1,",",ipl_misc1_1) ! cartilage open elements %
$   def_minV_mm  = f$element(2,",",ipl_misc1_1) ! defect min volume mm3
$   cort_th_min  = f$element(0,",",ipl_misc1_2) ! specify cortical bone min thickness
$   cort_th_max  = f$element(1,",",ipl_misc1_2) ! specify cortical bone max thickness
$   cort_op_dist = f$element(2,",",ipl_misc1_2) ! cortical open distance
$   cort_op_pc   = f$element(3,",",ipl_misc1_2) ! cortical open percent
$   bone_cl_dist = f$element(0,",",ipl_misc1_3) ! bone close distance
$   bone_cl_pc   = f$element(1,",",ipl_misc1_3) ! bone close percent
$   bone_cl_delta= f$element(2,",",ipl_misc1_3) ! bone close delta
$   
$!   icalc floor(('cort_th_min'-1)/2)            ! cortical open distance
$!   cort_op_dist = icalc_out
$
$   sh sym cart_op_*
$   sh sym cort_th_m*
$   sh sym cort_op*
$   sh sym bone_cl_*
$   sh sym def_minV_mm
$
$   call get_list_length n_sides 'ipl_misc1_0'
$   sh sym n_sides
$
$ goto next
$ next:
$
$! goto visualize 
$
$say "!-------------------------------------------------------------"
$say "! STEP 1:  Bone mask & bone surface mask"
$say "!-------------------------------------------------------------"
$
$
$! Segment bone with low threshold 
$    @ez:seg_gauss.com	     	'aim_filename' 'tmp_filename' 'ipl_lower1' 'ipl_upper1' 'ipl_sigma1' 'ipl_support1' 127
$
$! Remove small debris 
$    @ez:complab_vol            'tmp_filename' 'bone_filename' 'bone_cl_pc'
$
$! Close to have a plain bone mask
$    @ez:close.com				'bone_filename' 'bone_mask' 'bone_cl_dist' 'bone_cl_delta'
$    @ez:boundbox.com	  		'bone_mask' 'bone_mask' 0
$    @ez:aim_to_gobj.com        'bone_mask' 'bone_gobj' 0 0 5
$
$
$say "!-------------------------------------------------------------"
$say "! STEP 2:  Soft tissues mask"
$say "!-------------------------------------------------------------"
$
$! Segment soft tisues mask
$    @ez:seg_gauss.com	     	'aim_filename' 'tmp_filename' 'ipl_lower2' 'ipl_upper2' 'ipl_support2' 'ipl_sigma2' 127
$    @ez:mask_off.com			'tmp_filename' 'bone_mask' 'tmp_filename'     ! 'eval_logfile2'
$    @ez:open.com	         	'tmp_filename' 'soft_mask' 'cart_op_dist' 'cart_op_pc'
$    @ez:complab_slw.com        'soft_mask' 'soft_mask' 3%                    ! new 2022
$    @ez:aim_to_gobj.com        'soft_mask' 'soft_gobj' 0 0 5
$
$say "!-------------------------------------------------------------"
$say "! STEP 3:  Cortical and trab bone masks"
$say "!-------------------------------------------------------------"
$
$! Create max cortical thickness mask  
$    @ez:make_surface.com		'bone_mask' 'cort_max_mask' 0,1,0 'cort_th_max'
$    @ez:aim_to_gobj.com       	'cort_max_mask' 'cort_max_gobj' 
$
$ ! Create min cort thickness mask
$   @ez:make_surface.com		'bone_mask' 'cort_min_mask' 0,1,0 'cort_th_min'
$   @ez:aim_to_gobj.com        	'cort_min_mask' 'cort_min_gobj' 0 0 5
$
$!  Segment with high treshold
$   @ez:seg_gauss.com	     	'aim_filename' 'seg_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$
$!  Limit cort to max_thickness mask, then add min thickness layer
$   @ez:apply_gobj.com	        'seg_filename' 'cort_max_gobj' 'tmp_filename' 0 0
$   @ez:add_aims.com    		'tmp_filename' 'cort_min_mask' 'tmp_filename'
$
$!  Then remove trabeculae with open
$   @ez:open.com	            'tmp_filename' 'tmp_filename' 'cort_op_dist' 'cort_op_pc'
$   @ez:add_aims.com    		'tmp_filename' 'cort_min_mask' 'tmp_filename'
$   @ez:complab.com			    'tmp_filename' 'cort_mask' 
$   @ez:aim_to_gobj.com        	'cort_mask' 'cort_gobj' 0 0 5
$
$! Create trabecular bone mask
$   @ez:mask_off.com			'bone_mask' 'cort_mask' 'tmp_filename' 
$   @ez:open.com	         	'tmp_filename' 'trab_mask' 2 10% 
$   @ez:aim_to_gobj.com        	'trab_mask' 'trab_gobj' 0 0 5
$
$say "!-------------------------------------------------------------"
$say "! STEP 4:  Bone surface / condyle surface / Cartilage"
$say "!-------------------------------------------------------------"
$
$! Bone upper surface
$   @ez:make_surface.com		'bone_mask' 'bone_surf' 0,1,0 -5 
$   @ez:aim_to_gobj.com         'bone_surf' 'bone_surf_gobj' 
$
$! Create the condyle surface mask
$   @ez:make_surface.com		'bone_mask' 'surf_mask'  0,1,0 -'cort_th_min'
$   @ez:aim_to_gobj.com         'surf_mask' 'surf_gobj' 0 0 5
$
$! Cartsurf mask: cart + surf masks ie even if no cartilage is there, a layer is kept.
$   @ez:add_aims.com    		'soft_mask' 'surf_mask' 'cart_surf_mask'
$   @ez:complab_slw.com         'cart_surf_mask' 'cart_surf_mask' 3%
$   @ez:aim_to_gobj.com         'cart_surf_mask' 'cart_surf_gobj' 0 0 5
$
$
$say "!-------------------------------------------------------------"
$say "!  STEP 5:  Create joint space ROI for each condyle"
$say "!-------------------------------------------------------------"
$
$!   Get aim geo
$    @ez:get_geometry.com		'aim_filename'  aim_geo    
$ 
$    j = 0
$    j_loop5:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$      show symbol side_j
$
$      ! Define side-specific filenames
$      call suffix_it yroi_gobj_j 'org_gobj' 'side_j' 
$      show symbol yroi_gobj_j
$
$      ! check that gobj exists  
$      gobj__exists = f$search(yroi_gobj_j)
$      show symbol gobj__exists
$
$      if (gobj__exists .nes. "")
$       then 
$
$       ! Define side-specific filenames
$         call suffix_it roi_mask_j 'roi_mask' 'side_j' 
$         call suffix_it roi_gobj_j 'roi_gobj' 'side_j' 
$         call suffix_it joint_mask_j 'joint_mask' 'side_j' 
$         call suffix_it joint_gobj_j 'joint_gobj' 'side_j' 
$         call suffix_it bone_surf_j 'bone_surf' 'side_j' 
$         call suffix_it bone_surf_gobj_j 'bone_surf_gobj' 'side_j' 
$         call suffix_it bone_surf_x_j 'bone_surf_x' 'side_j' 
$         call suffix_it bone_surf_x_gobj_j 'bone_surf_x_gobj' 'side_j' 
$         sh sym *_j
$
$        ! Condyle ROI
$         @ez:apply_gobj.com	     'cart_surf_mask' 'yroi_gobj_j' 'tmp_filename' 0 0 
$         @ez:boundbox.com	  		 'tmp_filename' 'roi_mask_j' 0
$         @ez:aim_to_gobj.com        'roi_mask_j' 'roi_gobj_j' 0 0 5
$
$        ! dev 2022.06: changed bone_surf__pos_x to aim__pos_y 
$        ! apply condyle roi to bone surface roi & convert to gobj
$         @ez:apply_gobj.com	     'bone_surf' 'yroi_gobj_j' 'tmp_filename' 0 0 
$         @ez:boundbox.com	  		 'tmp_filename' 'bone_surf_j' 0
$         @ez:aim_to_gobj.com        'bone_surf_j' 'bone_surf_gobj_j' 0 0 5
$
$        ! Create joint space ROI by extruding bone_surf in Y into the joint space.
$        ! compute length of extrusion from aim_pos_y (top of image in uct_eval)
$        ! until bottom of bone_surface = surf_pos + surf_dim          
$         @ez:get_geometry.com		'bone_surf_j'  bone_surf_geo                
$         icalc 'bone_surf_geo__pos_y' + 'bone_surf_geo__dim_y' - 'aim_geo__pos_y' 
$         extr_dim = icalc_out
$         @ez:extrude_aim.com       'bone_surf_j' 'bone_surf_x_j'  Y 'aim_geo__pos_y','extr_dim'    
$         @ez:aim_to_gobj.com       'bone_surf_x_j' 'bone_surf_x_gobj_j' 0 0 5
$
$        ! remove bone from extruded object -> joint space + stuff
$         @ez:mask_off.com			'bone_surf_x_j' 'bone_mask' 'tmp_filename'   
$         @ez:complab.com	        'tmp_filename' 'tmp_filename' 1 1 127
$         @ez:add_aims.com    		'tmp_filename' 'bone_surf_j' 'joint_mask_j'
$         @ez:aim_to_gobj.com       'joint_mask_j' 'joint_gobj_j'  0 0 5
$
$
$     ! end j_loop5
$     else
$        say "!! ERROR!! File not found: ''yroi_gobj_j' "
$     endif
$     ! repeat step 5 for other side
$     if (j .lt. n_sides) then goto j_loop5 
$    
$ say "!-------------------------------------------------------------"
$ say "!  STEP 6:  Cartilage masks for each condyle"
$ say "!-------------------------------------------------------------"
$
$
$    j = 0
$    j_loop6:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$      show symbol side_j
$
$      call suffix_it yroi_gobj_j 'org_gobj' 'side_j' 
$      show symbol yroi_gobj_j
$
$      ! check that gobj exists  
$      gobj__exists = f$search(yroi_gobj_j)
$      if (gobj__exists .nes. "")
$       then 
$
$        ! Define side-specific filenames
$         call suffix_it joint_gobj_j 'joint_gobj' 'side_j' 
$         call suffix_it cart_mask_j 'cart_mask' 'side_j' 
$         call suffix_it cart_gobj_j 'cart_gobj' 'side_j' 
$         call suffix_it surf_mask_j 'surf_mask' 'side_j' 
$         call suffix_it surf_gobj_j 'surf_gobj' 'side_j' 
$         call suffix_it cart_surf_mask_j 'cart_surf_mask' 'side_j' 
$         call suffix_it cart_surf_gobj_j 'cart_surf_gobj' 'side_j' 
$         sh sym *_j
$
$        ! Intersect soft mask and roi -> cart mask
$          @ez:apply_gobj.com	      'soft_mask' 'joint_gobj_j' 'cart_mask_j' 0 0
$          @ez:aim_to_gobj.com        'cart_mask_j' 'cart_gobj_j' 0 0 5
$
$        ! Create the condyle surface mask
$          @ez:apply_gobj.com	      'surf_mask' 'yroi_gobj_j' 'surf_mask_j' 0 0
$          @ez:aim_to_gobj.com        'surf_mask_j' 'surf_gobj_j' 0 0 5
$
$        ! ROI mask = cart + surf masks 
$        ! ie even if no cartilage is there, a layer is kept.
$          @ez:apply_gobj.com	      'cart_surf_mask' 'yroi_gobj_j' 'cart_surf_mask_j' 0 0
$          @ez:aim_to_gobj.com        'cart_surf_mask_j' 'cart_surf_gobj_j' 0 0 5
$
$      ! end j_loop6
$      else
$        say "!! ERROR!! File not found: ''yroi_gobj_j' "
$      endif
$      ! repeat step 6 for other side
$      if (j .lt. n_sides) then goto j_loop6 
$
$say "!-------------------------------------------------------------"
$say "!  STEP 7:  Cartilage / defect masks for each condyle"
$say "!-------------------------------------------------------------"
$
$    @ez:get_geometry.com		'bone_mask' bone_geo		
$
$    j = 0
$    j_loop7:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$      show symbol side_j
$
$      call suffix_it yroi_gobj_j 'org_gobj' 'side_j' 
$      show symbol yroi_gobj_j
$
$      ! check that gobj exists  
$      gobj__exists = f$search(yroi_gobj_j)
$      if (gobj__exists .nes. "")
$       then 
$
$        ! Define side-specific filenames
$         call suffix_it cart_mask_j 'cart_mask' 'side_j' 
$         call suffix_it cart_gobj_j 'cart_gobj' 'side_j' 
$         call suffix_it cart_surf_mask_j 'cart_surf_mask' 'side_j' 
$         call suffix_it cart_surf_gobj_j 'cart_surf_gobj' 'side_j' 
$         call suffix_it cart_proj_gobj_j 'cart_proj_gobj' 'side_j' 
$         call suffix_it surf_mask_j 'surf_mask' 'side_j' 
$         call suffix_it surf_gobj_j 'surf_gobj' 'side_j' 
$         call suffix_it cart_surf_mask_j 'cart_surf_mask' 'side_j' 
$         call suffix_it cart_surf_gobj_j 'cart_surf_gobj' 'side_j' 
$         call suffix_it defect_mask_j 'defect_mask' 'side_j' 
$         call suffix_it defect_gobj_j 'defect_gobj' 'side_j' 
$         sh sym *_j
$
$        ! Project cart GOBJ in Y						
$         @ez:extrude_gobj.com    	'cart_gobj_j' 'cart_proj_gobj_j' y 'bone_geo__pos_y','bone_geo__dim_y'
$
$        ! Cartilage surface = condyle surface within projected cart_mask 
$         @ez:apply_gobj.com	   'surf_mask_j' 'cart_proj_gobj_j' 'cart_surf_mask_j' 0 0
$         @ez:aim_to_gobj.com      'cart_surf_mask_j' 'cart_surf_gobj_j' 0 0 5
$
$        ! Defect = difference between cart surface and condyle surface
$         @ez:mask_off.com			'surf_mask_j' 'cart_surf_mask_j' 'tmp_filename' 
$         @ez:complab_vol.com		'tmp_filename' 'defect_mask_j' 2% 
$         @ez:aim_to_gobj.com       'defect_mask_j' 'defect_gobj_j' 0 0 5
$
$      ! end j_loop7
$      else
$        say "!! ERROR!! File not found: ''yroi_gobj_j' "
$      endif
$      ! repeat step 5 for other side
$      if (j .lt. n_sides) then goto j_loop7 
$
$say "!-------------------------------------------------------------"
$say "! STEP 8:  Project condyle, cartilage and defect GOBJs to bone "
$say "!-------------------------------------------------------------"
$
$!   Compute min defect volume min_vol in vx
$    @ez:get_geometry.com		'bone_mask' bone_geo		
$    icalc floor('def_minV_mm' / ('bone_geo__els_x')^3)
$    def_minV_vx = icalc_out
$    sh sym def_minV_vx
$
$    j = 0
$    j_loop8:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$      show symbol side_j
$
$      ! Define side-specific filenames
$      call suffix_it yroi_gobj_j 'org_gobj' 'side_j' 
$      show symbol yroi_gobj_j
$
$      ! check that gobj exists  
$      gobj__exists = f$search(yroi_gobj_j)
$      sh sym gobj__exists
$
$      if (gobj__exists .nes. "")
$        then 
$
$        ! Define side-specific filenames
$        call suffix_it bone_cond_mask_j 'bone_cond_mask' 'side_j'
$        call suffix_it bone_cond_gobj_j 'bone_cond_gobj' 'side_j'
$        call suffix_it trab_cond_mask_j 'trab_cond_mask' 'side_j'
$        call suffix_it trab_cond_gobj_j 'trab_cond_gobj' 'side_j'
$        call suffix_it cort_cond_mask_j 'cort_cond_mask' 'side_j'
$        call suffix_it cort_cond_gobj_j 'cort_cond_gobj' 'side_j'
$        call suffix_it cart_proj_gobj_j 'cart_proj_gobj' 'side_j' 
$        call suffix_it bone_cart_mask_j 'bone_cart_mask' 'side_j'
$        call suffix_it bone_cart_gobj_j 'bone_cart_gobj' 'side_j'
$        call suffix_it trab_cart_mask_j 'trab_cart_mask' 'side_j'
$        call suffix_it trab_cart_gobj_j 'trab_cart_gobj' 'side_j'
$        call suffix_it cort_cart_mask_j 'cort_cart_mask' 'side_j'
$        call suffix_it cort_cart_gobj_j 'cort_cart_gobj' 'side_j'
$        sh sym *_j
$
$say "!-------------------------------------------------------------"
$say "!  STEP 8.1:  Project condyle and cartilage  "
$say "!-------------------------------------------------------------"
$        ! full condyle onto bone
$        @ez:apply_gobj.com	        'bone_mask' 'yroi_gobj_j' 'bone_cond_mask_j' 0 0
$        @ez:aim_to_gobj.com        'bone_cond_mask_j' 'bone_cond_gobj_j' 0 0 5
$
$        ! full condyle onto trab
$        @ez:apply_gobj.com	        'trab_mask' 'yroi_gobj_j' 'trab_cond_mask_j' 0 0
$        @ez:aim_to_gobj.com        'trab_cond_mask_j' 'trab_cond_gobj_j' 0 0 5
$
$       ! full condyle onto cort
$        @ez:apply_gobj.com	        'cort_mask' 'yroi_gobj_j' 'cort_cond_mask_j' 0 0
$        @ez:aim_to_gobj.com        'cort_cond_mask_j' 'cort_cond_gobj_j' 0 0 5
$
$        ! cartilage onto bone
$        @ez:apply_gobj.com	        'bone_mask' 'cart_proj_gobj_j' 'bone_cart_mask_j' 0 0
$        @ez:aim_to_gobj.com        'bone_cart_mask_j' 'bone_cart_gobj_j' 0 0 5
$
$        ! cartilage onto trab
$        @ez:apply_gobj.com	        'trab_mask' 'cart_proj_gobj_j' 'trab_cart_mask_j' 0 0
$        @ez:aim_to_gobj.com        'trab_cart_mask_j' 'trab_cart_gobj_j' 0 0 5
$
$        ! cartilage onto cort
$        @ez:apply_gobj.com	        'cort_mask' 'cart_proj_gobj_j' 'cort_cart_mask_j' 0 0
$        @ez:aim_to_gobj.com        'cort_cart_mask_j' 'cort_cart_gobj_j' 0 0 5
$
$say "!-------------------------------------------------------------"
$say "!   STEP 8.2:  Project defect if it exists"
$say "!-------------------------------------------------------------"
$
$       ! Define side-specific filenames
$        call suffix_it defect_mask_j 'defect_mask' 'side_j' 
$        call suffix_it defect_gobj_j 'defect_gobj' 'side_j' 
$        call suffix_it defect_proj_gobj_j  'defect_proj_gobj' 'side_j'
$        call suffix_it bone_def_mask_j  'bone_def_mask' 'side_j'
$        call suffix_it bone_def_gobj_j  'bone_def_gobj' 'side_j'
$        call suffix_it trab_def_mask_j  'trab_def_mask' 'side_j'
$        call suffix_it trab_def_gobj_j  'trab_def_gobj' 'side_j'
$        call suffix_it cort_def_mask_j  'cort_def_mask' 'side_j'
$        call suffix_it cort_def_gobj_j  'cort_def_gobj' 'side_j'
$        sh sym *_j
$
$       ! Test if defect exists (more than x mm3)
$        @ez:get_vox.com			'defect_mask_j' 'defect_mask_j' 'org_gobj' defect  
$        sh sym defect__obj_nr
$
$        if (defect__obj_nr .lt. 'def_minV_vx') 
$          then 
$            defect_'j'_exists :== FALSE
$            say "!! Defect mask volume =''defect__obj_nr' is below min volume of ''def_minV_vx'"
$
$          else
$            defect_'j'_exists :== TRUE
$
$          ! Project defect into bone mask
$            @ez:extrude_gobj.com    	'defect_gobj_j' 'defect_proj_gobj_j' y 'bone_geo__pos_y','bone_geo__dim_y'
$
$          ! defect onto bone
$            @ez:apply_gobj.com	        'bone_mask' 'defect_proj_gobj_j' 'bone_def_mask_j' 0 0
$            @ez:aim_to_gobj.com        'bone_def_mask_j' 'bone_def_gobj_j' 0 0 5
$
$          ! defect onto trab
$            @ez:apply_gobj.com	       'trab_mask' 'defect_proj_gobj_j' 'trab_def_mask_j' 0 0
$            @ez:aim_to_gobj.com       'trab_def_mask_j' 'trab_def_gobj_j' 0 0 5
$
$          ! defect onto cort
$            @ez:apply_gobj.com	        'cort_mask' 'defect_proj_gobj_j' 'cort_def_mask_j' 0 0
$            @ez:aim_to_gobj.com        'cort_def_mask_j' 'cort_def_gobj_j' 0 0 5
$        endif
$
$     else
$        say "!! ERROR!! File not found: ''yroi_gobj_j' "
$     endif
$     ! repeat step 8 for other side
$     if (j .lt. n_sides) then goto j_loop8 
$
$say "!-------------------------------------------------------------"
$say "! STEP 9:  Visualizations "
$say "!-------------------------------------------------------------"
$
$ visualize:
$
$    @ez:get_aim_header.com		'aim_filename' aim
$!    @ez:get_geometry.com		'bone_mask' bone_geo	
$
$!   Compute min defect volume min_vol in vx
$!    icalc floor('def_minV_mm' / ('bone_geo__els_x')^3)
$!    def_minV_vx = icalc_out
$!    sh sym def_minV_vx
$	
$
$! Visualize condyle ROIs on bone mask:
$    say "!! Visualizations 3D: "
$    copy/log 'bone_filename' 'vis2_filename'
$    j = 0
$    j_loop_v2:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$      call suffix_it yroi_gobj_j 'org_gobj' 'side_j' 
$
$     ! Specify neg value for each condyle and add to bone
$      @ez:set_value_gobj.com	'bone_filename' 'tmp_filename' 'yroi_gobj_j' -'j',0,0
$      @ez:add_aims.com    		'vis2_filename' 'tmp_filename' 'vis2_filename'
$
$      if (j .lt. n_sides) then goto j_loop_v2 ! repeat for each side
$
$    uct_3d_batch 'preset2_filename' 'vis2_filename' 'tif2_filename'
$    copy/log 'tif2_filename' 'tif_dir''aim__samp_namet'_vis2.tif 
$
$! Visualize cartilage and defects on bone mask
$    @ez:make_aim.com    'tmp_filename' 'bone_geo__pos' 'bone_geo__dim' 'bone_geo__off' 'bone_geo__els' char 0 ! empty canvas
$
$    j = 0
$    j_loop_v3:
$      side_j = f$element(j,",",ipl_misc1_0)
$      j = j + 1
$
$! 
$      call suffix_it defect_mask_j 'defect_mask' 'side_j' 
$      call suffix_it cart_mask_j 'cart_mask' 'side_j' 
$
$!       ! Test if defect exists (more than x mm3)
$!        @ez:get_vox.com			'defect_mask_j' 'defect_mask_j' 'org_gobj' defect  
$!        sh sym defect__obj_nr
$!
$!        if (defect__obj_nr .lt. 'def_minV_vx') 
$!          then 
$!            defect_'j'_exists :== FALSE
$!          else
$!            defect_'j'_exists :== TRUE
$!        endif
$
$      if (defect_'j'_exists .eqs. "TRUE") 
$        then
$          @ez:set_value.com		'defect_mask_j' 'defect_mask_j' 100 
$          @ez:add_aims.com    		'tmp_filename' 'defect_mask_j' 'tmp_filename'
$      endif
$      @ez:set_value.com		'cart_mask_j' 'cart_mask_j' 110 
$      @ez:add_aims.com    		'tmp_filename' 'cart_mask_j' 'tmp_filename'
$
$      if (j .lt. n_sides) then goto j_loop_v3 ! repeat for each side
$ 
$    @ez:add_aims.com    	'bone_filename' 'tmp_filename'  'vis3_filename'
$    uct_3d_batch 'preset3_filename' 'vis3_filename' 'tif3_filename'
$    copy/log 'tif3_filename' 'tif_dir''aim__samp_namet'_vis3.tif 
$
$ say "!-------------------------------------------------------------"
$ say "! STEP 8:  Purge / rename "
$ say "!-------------------------------------------------------------"
$
$   complete:
$   purge 'location'
$   purge 'tif_dir'
$
$!
$ say "  "
$ say "!! EZV6_TKA_MAKE_ROIS.COM: completed"
$ say "******************************************************************************" 
$           
$ exit
$ file_not_found:
$   say "!! ERROR: file not found..."
$   exit
$
$
$!-------------------------------------------------------------"
$! SUBROUTINES"
$!-------------------------------------------------------------"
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