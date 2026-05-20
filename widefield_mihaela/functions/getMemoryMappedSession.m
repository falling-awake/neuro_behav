function stack = getMemoryMappedSession(varargin)
    p = inputParser;
    addOptional(p, 'shapes', [], @isnumeric);
    addOptional(p, 'session_dir', @ischar);
    addOptional(p, 'rectout', [], @isnumeric)
    addOptional(p, 'output_file', 'stack.dat', @ischar);
    addOptional(p, 'downsample', false, @islogical);

    parse(p, varargin{:});
    shapes = p.Results.shapes;
    session_dir = p.Results.session_dir;
    rectout = p.Results.rectout;
    downsample = p.Results.downsample;
    cd(session_dir)
    tif_files = dir('*.tif');
    output_path = p.Results.output_file; % creates a file
    fid = fopen(output_path, 'wb');
    fwrite(fid, zeros(prod(shapes), 1, 'single'), 'single'); % allocate memory
    fclose(fid);
    stack = memmapfile(output_path, ...
        'Format', {'single',shapes,'frames'}, ...
        'Writable', true, ...
        'Offset', 0); % create memory map
    frame = 1;
    % fill the map
    for i = 1:length(tif_files)
        tif = tiffreadVolume(fullfile(tif_files(i).folder, tif_files(i).name));
        tif = single(tif);
        if downsample
            tif = tif(:,:,1:2:end);
        end
        if ~isempty(rectout)
            % modify here
            for j = 1:size(tif, 3)
                stack.Data.frames(:,:,frame) = tif(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)),j);
                frame = frame + 1;
            end
        else
            for j = 1:size(tif, 3)
                stack.Data.frames(:,:,frame) = tif(:,:,j);
                frame = frame + 1;
            end
        end
    end
end

%%
