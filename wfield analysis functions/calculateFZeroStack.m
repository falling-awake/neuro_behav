function f_zero = calculateFZeroStack(stack, varargin)
    p = inputParser;
    validateInteger = @(x) isnumeric(x) && all(mod(x,1) == 0);
    addOptional(p, 'chunkSize', 500, validateInteger);
    parse(p, varargin{:});
    chunkSize = p.Results.chunkSize; 
    numFrames = size(stack.Data.frames, 3);
    numChunks = ceil(numFrames / chunkSize);
    percentileValues = zeros(size(stack.Data.frames, 1), size(stack.Data.frames, 2), numChunks, 'like', stack.Data.frames);
  
    for i = 1:numChunks
        startFrame = (i-1) * chunkSize + 1;
        endFrame = min(i * chunkSize, numFrames);
        currentChunk = stack.Data.frames(:,:,startFrame:endFrame); % Load current chunk
        percentileValues(:,:,i) = prctile(currentChunk, 8, 3); % Note: Adjust if memory issues arise
    end
    
    % Combine the chunk-wise 8th percentiles into a final result
    % This simplistic approach might need refinement based on your specific needs
    f_zero = prctile(percentileValues, 8, 3);
end