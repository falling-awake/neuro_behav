function registerStack(reference, stack, how, session_dir)
 % how - how to register. 'all' - calculate a transormation matrix per
 % frame and register each frame in the session stack individually. 'byTif'
 % would calculate the transformation matrix per tif (256 frames)
 n_frames = size(stack.Data.frames, 3);
    if strcmp(how, 'all')
        for i = 1:n_frames
            frame = stack.Data.frames(:,:,i);
            tform = register2images(reference, frame, 0);
            stack.Data.frames(:,:,i) = imwarp(frame,tform,'OutputView',imref2d(size(reference)));
        end
    elseif strcmp(how, 'byTif')
        n_frames_per_tif = getNFramesPerTif(session_dir);
        n_tifs = fix(n_frames./n_frames_per_tif)+1;
        for tif_i = 1:n_tifs
            if tif_i == n_tifs
                stack_inds = cast((tif_i-1)*n_frames_per_tif+1:n_frames, 'uint8');
            else
                stack_inds = cast((tif_i-1)*n_frames_per_tif+1:tif_i*n_frames_per_tif, 'uint8');
            end
            stack_tifi = stack.Data.frames(:,:,stack_inds);
            avg_tif = nanmean(stack_tifi, 3);
            tform = register2images(reference,avg_tif,0);
            for i = stack_inds
                frame = stack.Data.frames(:,:,i);
                stack.Data.frames(:,:,i) = imwarp(frame,tform,'OutputView',imref2d(size(reference)));
            end
        end
    else
        error('Undefined registration strategy, options are all or byTif')
    end
end