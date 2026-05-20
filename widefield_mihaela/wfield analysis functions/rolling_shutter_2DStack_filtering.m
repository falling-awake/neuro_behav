function [stack] = rolling_shutter_2DStack_filtering(stack, shapes)

    % Build the kernel
    rows = shapes(1);
    cols = shapes(2);
    
    % Options you can tune
    % goodRadius = 2000;
    notchHalfWidth = 5; % Width of the excluded frequencies
    centerHalfHeightToLeave = 20; % 20 Horizontal frequencies to keep
    
    crow = int32(rows/2);
    ccol = int32(cols/2);
    maskFFT = ones(rows, cols, 'single');
    % maskFFT = cv.circle(maskFFT, [crow, ccol], goodRadius, 1, 'Thickness', -1);
    
    maskFFT((crow+centerHalfHeightToLeave):end, (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
    maskFFT(1:(crow-centerHalfHeightToLeave), (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
    
    %% FIlter the data!
    for cc = 1:size(stack.Data.frames,2)
        frame = stack.Data.frames(:, cc);
        frame = reshape(frame, shapes(1), shapes(2));
        dft = fft2(single(frame));
        dft_shift = fftshift(dft);
        fshift = dft_shift .* maskFFT;
        f_ishift = ifftshift(fshift);
        output_image = ifft2(f_ishift);
        output_image = abs(output_image);
        stack.Data.frames(:,cc) = reshape(output_image, shapes(1)*shapes(2),1);
    end 
end 


