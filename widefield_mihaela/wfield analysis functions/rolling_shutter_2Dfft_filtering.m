function [stack] = rolling_shutter_2Dfft_filtering(stack, shapes, chunk_idx)

% Build the kernel
chunk_indices = chunk_idx(1):chunk_idx(2);
rows = shapes(1);
cols = shapes(2);
X_resultant_kernel = fspecial('gaussian', [1, cols], cols/4);
Y_resultant_kernel = fspecial('gaussian', [rows, 1], rows/4);
resultant_kernel = X_resultant_kernel .* Y_resultant_kernel;
mask = 255 * resultant_kernel / norm(resultant_kernel);
sumFFT = [];


% Preview the FFT shape
for ff = chunk_indices(1:500)
    snapshot = stack.Data.frames(:, :, ff);
    snapshot(isnan(snapshot)) = 0;
    snapshot(isinf(snapshot)) = 0;
    snapshot = snapshot .* mask;
    dft = fft2(single(snapshot));
    dft_shift = fftshift(dft);
    try
        sumFFT = sumFFT + abs(dft_shift);
    catch
        sumFFT = abs(dft_shift);
    end
end

    %     figure;
    %     imagesc(log(sumFFT));

% Set up the mask for the filtering


% Options you can tune
% goodRadius = 2000;
notchHalfWidth = 10; % Width of the excluded frequencies
centerHalfHeightToLeave = 15; % 20 Horizontal frequencies to keep

crow = int32(rows/2);
ccol = int32(cols/2);
maskFFT = ones(rows, cols, 'single');
% maskFFT = cv.circle(maskFFT, [crow, ccol], goodRadius, 1, 'Thickness', -1);

maskFFT((crow+centerHalfHeightToLeave):end, (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
maskFFT(1:(crow-centerHalfHeightToLeave), (ccol-notchHalfWidth):(ccol+notchHalfWidth), 1) = 0;
%maskFFT(:, :, 2) = maskFFT(:, :, 1);
modifiedFFT = sumFFT .* maskFFT;

figure;
subplot(1, 2, 1), imagesc(log(sumFFT));
daspect([1,1,1])
title('Mean FFT of Data');
subplot(1, 2, 2), imagesc(log(modifiedFFT));
daspect([1,1,1])
title('Filtered FFT');

for ff = 1
    frame = stack.Data.frames(:,:,ff);
    dft = fft2(single(frame));
    dft_shift = fftshift(dft);
    fshift = dft_shift .* maskFFT;
    f_ishift = ifftshift(fshift);
    img_back = ifft2(f_ishift);
    img_back = abs(img_back);
    
    im_diff = frame - img_back;
    
    figure;
    tiledlayout(1,3)

    nexttile
    imagesc(frame);
    daspect([1,1,1])
    colorbar;
    title('Original')
    
    nexttile
    imagesc(img_back);
    daspect([1,1,1])
    colorbar;
    title('Filtered')
    
    figure;
    imagesc(im_diff);
    daspect([1,1,1])
    colorbar;
    title('Difference')
end

%% FIlter the data!

sumFFT = [];
% out_good_chunk = zeros(size(good_chunk));
big_chunk_indices = chunk_idx(1):500:chunk_idx(2);
if mod(chunk_idx(2), 500) ~= 0
    big_chunk_indices(end+1) = chunk_idx(2);
end
for cc = 1:length(big_chunk_indices)-1

    % Load chunk
    good_chunk = stack.Data.frames(:,:, big_chunk_indices(cc):big_chunk_indices(cc+1)-1);

    % Loop through frames
    for ff = 1:size(good_chunk, 3)

        frame = good_chunk(:, :, ff);
        dft = fft2(single(frame));
        dft_shift = fftshift(dft);
        fshift = dft_shift .* maskFFT;
        f_ishift = ifftshift(fshift);
        output_image = ifft2(f_ishift);
        output_image = abs(output_image);
        good_chunk(:, :, ff) = output_image;
        try
            sumFFT = sumFFT + abs(dft_shift);
        catch
            sumFFT = abs(dft_shift);
        end

    end % Loaded chunk loop

    % Return the chunk to the stack
    stack.Data.frames(:,:, big_chunk_indices(cc):big_chunk_indices(cc+1)-1) = good_chunk;

end % Loop for loading chunks


end