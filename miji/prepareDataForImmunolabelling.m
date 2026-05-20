function prepareDataForImmunolabelling(tiffsToProcess, DIRS, sessionIDs, options)

% May want to incorporate info from multiple sheared stacks to get the full
% set all at once. 
% - For now it will just have to be run multiple times. 


arguments
    tiffsToProcess % Cell array of tiff names to be run
    DIRS
    sessionIDs
    options.stepSize = 20;
    options.registerTiffs logical = 1
end

% Files required:
% - Suite2p output
%   - Mean images
%   - ROI masks
%   - ROI Id numbers
% - Anaesthetised stack
% - Transformed immuno stack
% - Sheared immuno stack

for sess = 1:length(tiffsToProcess) % Placeholder

abortMatchingSession = 0;

tiffInput = tiffsToProcess{sess};

%% Setup MIJI
try MIJ.closeAllWindows; MIJ.exit; catch; end
% Open Fiji
% If the "ImageJ" window is too small, set "GUI scale" in the
% Edit>Options>Appearance dialog to a value greater then 1.0.

mr = matlabroot;
matlabJavaFolder = fullfile(mr, 'java', 'jar');
javaaddpath(fullfile(matlabJavaFolder, 'mij.jar'));

matlabJavaData = dir(matlabJavaFolder);
for fName = {matlabJavaData.name}
    [idx, matchedName] = regexp(fName, regexptranslate('wildcard', 'ij*jar'), 'start', 'match');
    if ~isempty(idx{1}) && idx{1} == 1
        javaaddpath(fullfile(matlabJavaFolder, matchedName{1}{1}));
    end
end

Miji;
IJ = ij.IJ();

%% Fetch Plane numbers
% Extract relevant info from the tiff header usiing python. 
[pyStatus, pyHeaderInfo] = system(sprintf('conda activate suite2p && python "%s\\si_header_cmd.py" -i %s', DIRS.localdir_iMag, fullfile(DIRS.rootdir_tiff, tiffInput)));
if pyStatus == 0
    headerInfo = convertCommandlineToCell(pyHeaderInfo);
else
    error(['Error in si_header_cmd.py - ', pyHeaderInfo])
end

nplanesTot = headerInfo{contains(headerInfo(:,1), 'nPlanes'), 2};
nplanesToDiscard = headerInfo{contains(headerInfo(:,1), 'numDiscardFrames'), 2};
nplanesCorrected    = nplanesTot - nplanesToDiscard;

%% Get suite2p directory
underscores = regexp(tiffInput, '_', 'start');
selectedTiff = tiffInput(1:underscores(end)-1);
sessionDir = fullfile(DIRS.processedFolder, selectedTiff);

%% Get immuno data directory and file names
sessInfo = strsplit(sessionIDs{ismember(tiffsToProcess, tiffInput)}, '_');

% For testing:
siteImmunoDir = fullfile(DIRS.immunoFolder, sessInfo{1}, sessInfo{3}); 
% siteImmunoDir = 'W:\Data\Marian\From Dylan\VIP006';

if ~isfolder(siteImmunoDir)
   error('No aligned immuno images for the selected session.') 
end

immunoFiles = dir(siteImmunoDir);
immunoFileNames = {immunoFiles.name};
transformedFiles = immunoFileNames(cellfun(@(x) contains(x, 'Transformed', 'IgnoreCase', 1), immunoFileNames));
shearedFiles = immunoFileNames(cellfun(@(x) contains(x, 'sheared', 'IgnoreCase', 1), immunoFileNames));

% If multiple sessions have been processed ask the user to select
if length(transformedFiles) > 1
    [tfPick,tf] = listdlg('ListString',transformedFiles, 'PromptString', 'Select matching transformed immuno stack:',...
        'SelectionMode', 'single', 'ListSize', [500,150]);
    if tf
        selectedTransform = transformedFiles{tfPick};
    else
        warning('Skipping session because no matching transformed immuno file was selected')
        continue
    end
else
    selectedTransform = transformedFiles{1};
end

% Check there is a sheared version of the transformed file. If not make
% one.
underscoresTf = regexp(selectedTransform, '_', 'start');
clippedTfFile = selectedTransform(1:underscoresTf(end)-1);
matchedShear = shearedFiles(contains(shearedFiles, clippedTfFile));

selectedShear = [];
if length(matchedShear) == 1
    selectedShear = matchedShear{1};
elseif length(matchedShear) > 1
    % Request user input
    [shPick,tf] = listdlg('ListString',matchedShear, 'PromptString', 'More than one matching sheared files, please select appropriate one:',...
        'SelectionMode', 'single', 'ListSize', [500,150]);
    if tf
        selectedShear = matchedShear{shPick};
    end
end


%% Load suite2p output data

% Load data from the segmentation block
recSess = struct();
recSess.data = cell(nplanesCorrected, 1);
for plane = 1:nplanesCorrected % get info from planes
    % to save time load only the parts needed, ops, stat and iscell
    recSess.data{plane} = load(sprintf('%s\\suite2p\\plane%d\\Fall.mat',sessionDir,plane-1),'ops','stat','iscell');
    
    % Load the iscell file made after cell selection is done.
    tmp = sprintf('%s\\suite2p\\plane%d\\iscell.npy',sessionDir, plane-1);
    if exist(tmp, 'file')
        recSess.data{plane}.iscell_imag = readNPY(tmp);
    else
        recSess.data{plane}.iscell_imag = [];
        warning('cannot find %s. Skipping session',tmp);
        abortMatchingSession = 1;
        break
    end
end

% Skip to the next session if there isn't an iscell_imag file. 
if abortMatchingSession
    continue
end

% only keep cells
for plane = 1:nplanesCorrected
    if ~isempty(recSess.data{plane}.iscell_imag)
        cellok = find(recSess.data{plane}.iscell_imag(:,1)==1);
        
        recSess.data{plane}.old.iscell      = recSess.data{plane}.iscell; % save some stuff to keep track of on which 'Fall.mat' file the results were based
        recSess.data{plane}.old.iscell_imag = recSess.data{plane}.iscell; % save some stuff to keep track of on which 'iscell_imag.npy' file the results were based
        
        recSess.data{plane}.cellok      = cellok;
        recSess.data{plane}.stat        = recSess.data{plane}.stat(cellok);
        recSess.data{plane}.iscell      = recSess.data{plane}.iscell(cellok,:);
        recSess.data{plane}.iscell_imag = recSess.data{plane}.iscell_imag(cellok,:);
    end
end

% create for each planes mask (based on getROISfromS2P.m)
for plane = 1:length(recSess.data)
    recSess.data{plane}.masks = zeros(recSess.data{plane}.ops.Lx,recSess.data{plane}.ops.Ly);
    for cc = 1:length(recSess.data{plane}.stat)
        ypix = recSess.data{plane}.stat{cc}.ypix;
        xpix = recSess.data{plane}.stat{cc}.xpix;
        opix = recSess.data{plane}.stat{cc}.overlap;
        ypix(opix)=[];
        xpix(opix)=[];
        for p = 1:length(xpix)
            recSess.data{plane}.masks(ypix(p),xpix(p)) = cc;
        end
    end
end

%% Load immuno images
% IJ.openImage(fullfile(siteImmunoDir, selectedTransform)).show();
% transforedStack = char(MIJ.getCurrentTitle);

transformPath = fullfile(siteImmunoDir, selectedTransform);
IJ.openImage(transformPath).show();
transformedStack = char(MIJ.getCurrentTitle);

transformInfoPath = extractImageInfo(MIJ, IJ, transformedStack, transformPath);
transformInfo = fetchImageDetails(transformInfoPath, {'nChans'});
MIJ.run('Clear Results');

% If no sheared stack is selected - make one
if isempty(selectedShear)
    % Shear file
    selectedShear = replace(selectedTransform, 'Transformed', 'Sheared'); %'Transformed.tif', 'Sheared.tif');
    shearSavePath = fullfile(siteImmunoDir, selectedShear);
    shearedStack = shearImmunoStack(MIJ, IJ, transformedStack, shearSavePath, transformInfo.nChans);
    MIJ.run('Clear Results');
else
    shearSavePath = fullfile(siteImmunoDir, selectedShear);
    IJ.openImage(shearSavePath).show();
    shearedStack = char(MIJ.getCurrentTitle);
end
IJ.runMacro('setTool("multipoint");');

%% Ask for user selection of matching plane

meanImageStack = nan([size(recSess.data{1}.ops.meanImg), nplanesCorrected]);
for mi = 1:nplanesCorrected
    meanImageStack(:,:,mi) = recSess.data{mi}.ops.meanImg;
end
MIJ.createImage(meanImageStack)
IJ.runMacro(sprintf('rename("%s")', selectedTiff));

matchImages = 1;
while matchImages
    
    % Allow option of reshearing file
    inp = questdlg('Please select matching planes:', 'Sheared plane identification', 'Done', 'Reshear immuno', 'Done');
    if strcmp(inp, 'Done')
        
        [recResults, axesRec] = fetchSelectedCoords(MIJ, IJ, selectedTiff);
        [shearResults, axesShear] = fetchSelectedCoords(MIJ, IJ, shearedStack);
        
        if size(recResults,1)~=size(shearResults,1)
            uiwait(msgbox('Unequal point selection, revise'));
            matchImages = 1;
            continue
        end
        
        
        matchImages = 0;
        
        IJ.runMacro(['selectWindow("' selectedTiff '");']);
        IJ.run("Close");
        
    elseif strcmp(inp, 'Reshear immuno')
        IJ.runMacro(['selectWindow("' shearedStack '");']);
        IJ.run("Close");
        
        shearedStack = shearImmunoStack(MIJ, IJ, transformedStack, shearSavePath, transformInfo.nChans);
        MIJ.run('Clear Results');
        IJ.runMacro('setTool("multipoint");');
        
    end
    
end

shearInfoPath = extractImageInfo(MIJ, IJ, shearedStack, shearSavePath);
shearInfo = fetchImageDetails(shearInfoPath, {'depth'});

recordingPlane = recResults(1, axesRec(3));
shearPlane = shearResults(1, axesShear(3));

stepLocations = [0; (1:nplanesCorrected-1)' * options.stepSize] - ((recordingPlane-1)*(options.stepSize));
matchedSteps = stepLocations + shearPlane;

%% Align the sheared images
if options.registerTiffs
PointsInVivo = recResults(:,axesRec);
PointsImmuno = shearResults(:,axesShear);

% Centre both groups of points
PointsInVivo = PointsInVivo-repmat(mean(PointsInVivo,1),[size(PointsInVivo,1),1]);
PointsImmuno = PointsImmuno -repmat(mean(PointsImmuno,1),[size(PointsImmuno,1),1]);

% %     % Check for number of points being equal in the two selections
% %     if size(PointsInVivo,1)~=size(PointsImmuno,1)
% %         uiwait(msgbox('Unequal point selection, revise'));
% %         continueRegistering = 1;
% %     else
% Calculate transformation matrix
[regParams,Bfit,ErrorStats] = absor(PointsImmuno',PointsInVivo'); % from immuno to 2p
T = regParams.M'; % Update the matrix
tform = affine3d(T);

% can directly transform in imageJ using this, and it will
% transform all the immuno chanels.
Tprime = T';
save(fullfile(siteImmunoDir,'T.txt'), 'Tprime', '-ASCII');
IJ.runMacro(['selectWindow("' shearedStack '");']);
str1 = ['run("TransformJ Affine", "matrix=[',fullfile(siteImmunoDir,'T.txt'),'] interpolation=Linear background=0.0 adjust");'];
str1 = strrep(str1,'\','/');
IJ.runMacro(str1);
end

%% Extract appropriate images from sheared stack

recordingDims = size(meanImageStack);

shearInfo.matchedImages = cell(nplanesCorrected, transformInfo.nChans);
for pp = 1:nplanesCorrected
    for ch = 1:transformInfo.nChans
        if matchedSteps(pp) >= 1 && matchedSteps(pp) <= shearInfo.depthPix
            
            IJ.runMacro(['selectWindow("' shearedStack '");']);
            MIJ.run("Make Substack...", sprintf("channels=%d slices=%d", ch, matchedSteps(pp)));
            tempPlane = char(MIJ.getCurrentTitle);
            shearInfo.matchedImages{pp, ch} = imresize(MIJ.getImage(tempPlane), recordingDims(1:2));
            IJ.run("Close");
        else
            shearInfo.matchedImages{pp, ch} = nan(recordingDims(1), recordingDims(2));
        end
    end
end

%% Perform image alignment

% compute translation between img.data and img_bothchannels.data
% % for plane = 1:nplanesCorrected
% %     if all(isnan(shearInfo.matchedImages{plane, 4}))
% %         continue
% %     end
% %     
% %     meanImg              = meanImageStack(:,:,plane);
% %     meanImg_bothchannels = shearInfo.matchedImages{plane, 4};
% %     sz = size(meanImg);
% %     
% % %     if 0, % test
% % %         yshift = 10;
% % %         xshift = 50;
% % %         
% % %         % dimension of matrix!
% % %         xform = [ 1  0  0
% % %             0  1  0
% % %             yshift xshift  1 ];
% % %         
% % %         tform_translate = maketform('affine',xform);
% % %         meanImg = imtransform(meanImg_bothchannels, tform_translate,...
% % %             'XData', [1 size(meanImg,2)],...
% % %             'YData', [1 size(meanImg,1)]);
% % %     end
% %     
% %     brd = [100,100];
% %     % compute transform from 'new' to 'old'
% %     IMGnew = meanImg_bothchannels(brd(1)+1:sz(1)-brd(1),brd(2)+1:sz(2)-brd(2));
% %     IMGold = meanImg(brd(1)+1:sz(1)-brd(1),brd(2)+1:sz(2)-brd(2));
% %     
% %     [optimizer, metric]  = imregconfig('multimodal');
% %     optimizer.MaximumIterations = 100;
% %     %[tform] = imregtform(IMGnew,IMGold,'similarity',optimizer,metric); % tform is new to old
% %     [tform] = imregtform(IMGnew,IMGold,'translation',optimizer,metric); % tform is new to old
% %     
% %     tform.T = round(tform.T);
% %     
% %     % register segmentation image to red channel
% %     meanImg_registered = imwarp(meanImg_bothchannels,tform,'OutputView',imref2d(size(meanImg)));
% %     
% % %     % also move masks
% % %     MSK            = recSess.data{plane}.MSK;
% % %     MSK_registered = 0*recSess.data{plane}.MSK;
% % %     cl=unique(MSK);cl(cl==0)=[];
% % %     for i=1:length(cl)
% % %         tmpmsk     = MSK==cl(i);
% % %         tmpmsk_reg = imwarp(tmpmsk,tform,'OutputView',imref2d(size(meanImg_bothchannels)));
% % %         MSK_registered(tmpmsk_reg) = cl(i);
% % %     end
% % %     
% % %     recSess.data{plane}.MSK_registered     = MSK_registered;
% % %     recSess.data{plane}.meanImg_registered = meanImg_registered;
% %     
% %     if 0
% %         clim=[-500.00,2000.00];
% %         close all;
% %         figure;
% %         subplot(3,2,2);
% %         imagesc(meanImg_bothchannels);
% %         hold on;patch([brd(1)+1,brd(1)+1,sz(1)-brd(1),sz(1)-brd(1)],[brd(2)+1,sz(2)-brd(2),sz(2)-brd(2),brd(2)+1],...
% %             [1 1 1],'FaceColor','none','EdgeColor',[1 1 1]);
% %         caxis(clim);
% %         subplot(3,2,3);
% %         imagesc(meanImg);
% %         hold on;patch([brd(1)+1,brd(1)+1,sz(1)-brd(1),sz(1)-brd(1)],[brd(2)+1,sz(2)-brd(2),sz(2)-brd(2),brd(2)+1],...
% %             [1 1 1],'FaceColor','none','EdgeColor',[1 1 1]);
% %         caxis(clim);
% %         subplot(3,2,4);
% %         imagesc(meanImg_registered);
% %         caxis(clim);
% %         subplot(3,2,5);
% %         imagesc(MSK);
% %         subplot(3,2,6);
% %         imagesc(MSK_registered);
% %     end
% % end

%% Open the app with the loaded data
recSess.name = selectedTiff;

% Get filename for previous labelling
prevLabelFile = fullfile(sessionDir, sprintf('%s_roi_immuno_labels.mat', selectedTiff));
backupLabelPath = fullfile(sessionDir, sprintf('%s_immunolabels_%s.mat', selectedTiff, datestr(now, 'ddmmyyyy_HHMMSS')));

imApp = immunolabelling_app(recSess, meanImageStack, shearInfo, prevLabelFile, backupLabelPath);
waitfor(imApp,'doneLabelling')
% Saving happens in app
% % roiTags = imApp.roiLabels;
close(imApp.UIFigure)



end
end