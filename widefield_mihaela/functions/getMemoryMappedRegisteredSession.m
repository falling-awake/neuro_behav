function stack = getMemoryMappedRegisteredSession(varargin)
    p = inputParser;
    validAffine2d = @(x) validateattributes(x, {'affine2d'}, {});
    addOptional(p, 'shapes', [], @isnumeric);
    addOptional(p, 't_form',[], validAffine2d)
    addOptional(p, 'session_dir', @ischar);
    addOptional(p, 'rectout', [], @isnumeric)
    addOptional(p, 'output_file', 'stack.dat', @ischar);
    addOptional(p, 'downsample', false, @islogical);
    addOptional(p, 'rot_90_right', false, @islogical);

    parse(p, varargin{:});
    shapes = p.Results.shapes;
    session_dir = p.Results.session_dir;
    rectout = p.Results.rectout;
    downsample = p.Results.downsample;
    t_form = p.Results.t_form;
    rot_90_right = p.Results.rot_90_right;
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
    first_tif = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
    reference = squeeze(mean(first_tif, 3, 'omitnan'));
    if rot_90_right
        reference = rot90(reference, -1);
    end
    for i = 1:length(tif_files)
        tif = tiffreadVolume(fullfile(tif_files(i).folder, tif_files(i).name));
        tif = single(tif);
        if downsample
            tif = tif(:,:,1:2:end);
        end
        if ~isempty(rectout)
            % modify here
            for j = 1:size(tif, 3)
                if ~isempty(t_form)
                    h = fspecial('gaussian', [2, 2], 1); % Gaussian filter
                    f = squeeze(tif(:,:,j));
                    if rot_90_right
                        f = rot90(f, -1);
                    end
                    filtered = imfilter(f, h);
                    single_frame = imwarp(filtered, t_form, 'OutputView', imref2d(size(reference)), 'InterpolationMethod', 'bicubic');
                else
                    h = fspecial('gaussian', [2,2], 1);
                    f = squeeze(tif(:,:,j));
                    if rot_90_right
                        f = rot90(f, -1);
                    end
                    single_frame = imfilter(f, h);
                end
                single_frame = single_frame(round(rectout(2)):round(rectout(2)+rectout(4)), round(rectout(1)):round(rectout(1)+rectout(3)));
                stack.Data.frames(:,frame) = reshape(single_frame, shapes(1), 1);
                frame = frame + 1;
            end
        else
            for j = 1:size(tif, 3)
                if ~isempty(t_form)
                    h = fspecial('gaussian', [2,2], 1);
                    f = squeeze(tif(:,:,j));
                    if rot_90_right
                        f = rot90(f, -1);
                    end
                    filtered = imfilter(f, h);
                    single_frame =  imwarp(filtered, t_form, 'OutputView', imref2d(size(reference)));
                else
                    h = fpspecial('gaussian', [2,2], 1);
                    f = squeeze(tif(:,:,j));
                    if rot_90_right
                        f = rot90(f, -1);
                    end
                    single_frame = imfilter(f, h);
                end
                stack.Data.frames(:,frame) = reshape(single_frame, shapes(1), 1);
                frame = frame + 1;
            end
        end
    end
end
