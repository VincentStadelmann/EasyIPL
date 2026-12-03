$ @ez:init    
$ say "=========================================================="
$ say "!!  EZV6_JSW_AUTOCONTOUR.COM                "
$ say "!!  2018.03.23 V.Stadelmann         "
$ say "!!   Segments joint and identify prox / distal components "
$ say "!!                                  "
$ say "=========================================================="
$
$!  ====================   Filenames   ====================================
$   filename 		  ==  f$parse(ipl_isq,,,"name")
$   location 		  ==  f$parse(ipl_isq,,,"device") + f$parse(ipl_isq,,,"directory")
$   @ue:ezv6_jsw_autocontour_filenames.com
$
$!-------------------------------------------------------------
$! STEP 1: Segmentation
$!-------------------------------------------------------------
$    @ez:isq_to_aim_gobjfit.com	    'isq_filename' 'ipl_gobj0' 'aim_filename' 1 0
$    @ez:seg_gauss.com	     	    'aim_filename' 'seg_filename' 'ipl_lower0' 'ipl_upper0' 'ipl_sigma0' 'ipl_support0' 127
$
$!-------------------------------------------------------------
$! STEP 2: Identify two biggest objects and crop
$!-------------------------------------------------------------
$
$    @ez:complab      'seg_filename' 'obj1_file' 1 1 
$    @ez:complab      'seg_filename' 'obj2_file' 2 2
$    @ez:boundbox     'obj1_file' 'obj1_file' 
$    @ez:boundbox     'obj2_file' 'obj2_file' 
$
$!-------------------------------------------------------------
$! STEP 3: Determine which object is prox and which is dist
$!-------------------------------------------------------------
$
$	@ez:get_geometry     'obj1_file' obj1 
$	@ez:get_geometry     'obj2_file' obj2 
$
$   if ('obj1__pos_y' .lt.  'obj2__pos_y') 
$     	then
$       	copy 'obj1_file' 'prox_file'
$       	copy 'obj2_file' 'dist_file'
$   else 
$   	if ('obj2__pos_y' .lt.  'obj1__pos_y') 
$   		then 
$             copy 'obj2_file' 'prox_file'
$             copy 'obj1_file' 'dist_file'
$     	else
$           exit
$   	endif
$	endif
$
$!-------------------------------------------------------------
$! STEP 4:  Create masks and gobjs
$!-------------------------------------------------------------
$
$   @ez:close					'prox_file' 'tmp_file' 'close_dist' 
$   @ez:boundbox_z_fill_offset	'tmp_file' 'prox_mask' 'ipl_support0'
$   @ez:aim_to_gobj        		'prox_mask' 'prox_gobj'
$
$   @ez:close					'dist_file' 'tmp_file' 'close_dist' 
$   @ez:boundbox_z_fill_offset	'tmp_file' 'dist_mask' 'ipl_support0'
$   @ez:aim_to_gobj        		'dist_mask' 'dist_gobj'
$
$ say "  "
$ say "!! EEZV6_JSW_AUTOCONTOUR: completed"
$ say "=========================================================="
$ exit