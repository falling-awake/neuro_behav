function reg_stack=apply_tform_to_stack(fname, tform)

im_stack=core.read_tif_3d(fname);
[r c t]=size(im_stack);

reg_stack=nan(size(im_stack));
for j=1:t
    
    tmp=squeeze(im_stack(:,:,j));
    reg_stack(:,:,j)= imwarp(tmp,tform,'OutputView',imref2d(size(tmp)));
end