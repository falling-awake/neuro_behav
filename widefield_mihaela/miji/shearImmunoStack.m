function shearedStack = shearImmunoStack(MIJ, IJ, inputWindow, savePath, nChans, options)

arguments
    MIJ
    IJ
    inputWindow char
    savePath char
    nChans double = 4
    options.transformInFiji logical = 1
end

%% Get the save directory
[outputDir, ~] = fileparts(savePath);

%% Get the shear factor
prompt = {'Enter image height (um):','Enter volume stepsize (um):'};
dlgtitle = 'Shear factor info';
dims = [1 35];
definput = {'400','20'};
shearAnswer = inputdlg(prompt,dlgtitle,dims,definput);

frameYdist = str2double(shearAnswer{1}); % um
interPlaneDist = str2double(shearAnswer{2}); % um
shearFactor = -(interPlaneDist/frameYdist);

% May need to alter this based on the differnece between confocal planes.

if sign(shearFactor)==1; warning('Warning: shear factor should usually be negative');end

%% Calculate the transformation to apply
Tshear = eye(4); % Initiate affine transformation matrix
Tshear(2,3)= shearFactor; % Add shear in Z
shearTform = affine3d(Tshear);
shearTpath = fullfile(outputDir, sprintf('Tshear_%s.txt', datestr(now, 'ddmmyyyy_HHMMSS')));
TshearPrime = Tshear';
save(shearTpath, 'TshearPrime', '-ASCII');

%% Apply the transformation
if options.transformInFiji
    IJ.runMacro(['selectWindow("' inputWindow '");']);
    IJ.runMacro(['run("TransformJ Affine", "matrix=[',replace(shearTpath, '\','/'),'] interpolation=Linear background=0.0 adjust");']);
else
    % Non-imagej one may need some work - DMJ
    
    % Load Immuno stack into Matlab
    fprintf('Loading immuno stack into Matlab\n')
    ImgImmuno = MIJ.getImage(inputWindow);
    
    for chan = 1:nChans
        ImmunoData{chan} = ImgImmuno(:,:,chan:nChans:end);
    end
    
    % Apply transform to immuno stacks
    for chan = 1:immunoInfo.nChans
        fprintf('Calculating transform\n')
        ImmunoTformed = imwarp(ImmunoData{chan},shearTform);
        fprintf('Displaying image in FIJI\n')
        MIJ.createImage(ImmunoTformed)
        str1 = ['rename("TformedChan' num2str(chan) '");']; IJ.runMacro(str1);
    end
    
    % Put into combined stack
    fprintf('Merge channels\n')
    MIJ.run("Merge Channels...", "c1=[TformedChan1] c2=[TformedChan2] c3=[TformedChan3] c4=[TformedChan4]");
    IJ.runMacro('Stack.setDisplayMode("grayscale");');
end

%% Save the sheared stack

shearedStack = char(MIJ.getCurrentTitle);
IJ.runMacro(['selectWindow("' shearedStack '");']);
fnamesave = strrep(savePath,'\','/');
IJ.runMacro(['saveAs("Tiff", "' fnamesave '");']);
shearedStack = char(MIJ.getCurrentTitle);

end