function shapes = getStackShape(session_dir)
    cd(session_dir)
    tif_files = dir('*.tif');
    shapes = zeros(1,3);
    first_tif = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
    last_tif = tiffreadVolume(fullfile(tif_files(end).folder, tif_files(end).name));
    shapes(1:2) = [size(first_tif, 1), size(first_tif, 2)];
    shapes(end) = (length(tif_files)-1)*size(first_tif, 3) + size(last_tif, 3);
end