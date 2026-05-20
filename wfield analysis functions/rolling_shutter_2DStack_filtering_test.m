function [stack] = rolling_shutter_2DStack_filtering_test(stack, shapes, inds)

    % Build the kernel
    rows = shapes(1);
    cols = shapes(2);
    
    % Options you can tune
    % goodRadius = 2000;
    notchHalfWidth = 5; % Width of the excluded frequencies
    centerHalfHeightToLeave = 20; % 20 Horizontal frequencies to keep
    filtered_series = zeros(rows*cols, length(inds(1):inds(2)), 'single');
    crow = int32(rows/2);
    ccol = int32(cols/2);
    maskFFT = ones(rows, cols, 'single');
    % maskFFT = cv.circle(maskFFT, [crow, ccol], goodRadius, 1, 'Thickness', -1);
    
    maskFFT((crow+centerHalfHeightToLeave):end, (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
    maskFFT(1:(crow-centerHalfHeightToLeave), (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
%     
%     for i = 1:rows
%         for j = 1:cols
%             if abs(i - crow) > centerHalfHeightToLeave && abs(j - ccol) <= notchHalfWidth
%                 maskFFT(i,j) = 0;
%             else
%                 a = -(((i-crow)^2+(j-ccol)^2)/(2*notchHalfWidth^2));
%                 maskFFT(i,j) = exp(double(a));
%             end
%         end
%     end
    for cc = inds(1):inds(2)
        frame = stack.Data.frames(:, cc);
        frame = reshape(frame, shapes(1), shapes(2));
        dft = fft2(single(frame));
        dft_shift = fftshift(dft);
        fshift = dft_shift .* maskFFT;
        f_ishift = ifftshift(fshift);
        output_image = ifft2(f_ishift);
        output_image = abs(output_image);
        filtered_series(:,cc) = reshape(output_image, shapes(1)*shapes(2),1);
    end 
    avg_dft_shift = zeros(rows, cols, 'single');
    avg_filtered_shift = zeros(rows, cols, 'single');
    for i = inds(1):inds(2)
        original_frame = reshape(stack.Data.frames(:, i), rows, cols);
        filtered_frame = reshape(filtered_series(:, i), rows, cols);
        dft_filtered = fft2(single(filtered_frame));
        dft_original = fft2(single(original_frame));
        dft_shift_filtered = fftshift(dft_filtered);
        dft_shift_original = fftshift(dft_original);
        avg_dft_shift = abs(dft_shift_original) + avg_dft_shift;
        avg_filtered_shift = abs(dft_shift_filtered) + avg_filtered_shift;
    end
    avg_dft_shift = avg_dft_shift/(length(inds(1):inds(2)));
    avg_filtered_shift = avg_filtered_shift/(length(inds(1):inds(2)));

    avg_magnitude_spectrum = log(avg_dft_shift + 1);
    avg_magnitude_filtered = log(avg_filtered_shift + 1);

    figure
    subplot(3,2,1)
    imshow(avg_magnitude_spectrum, []);
    title('Averaged Magnitude Spectrum of original Images');
    
    subplot(3,2,2)
    imshow(avg_magnitude_filtered, []);
    title('Averaged Magnitude Spectrum of Filtered Images');
    
    subplot(3,2,3)
    mean_orig = reshape(mean(stack.Data.frames(:, inds(1):inds(2)), 2), shapes(1), shapes(2));
    imagesc(mean_orig)
    daspect([1 1 1])
    title('Average original image')
    subplot(3,2,4)
    mean_filtered = reshape(mean(filtered_series, 2), shapes(1), shapes(2));
    imagesc(mean_filtered)
    daspect([1 1 1])
    title('Average image after filtering')

    subplot(3,2,5)
    imagesc(mean_orig - mean_filtered)
    impixelinfo
    clim([-10 10])
    daspect([1 1 1])
    

    %% FIlter the data!

end 

