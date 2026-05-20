function runAnalysisVO(session_dir, analysis_folder, session_name)

    grand_location = 'E:\data\';
    raw_data = '1photon\raw';
    analysis_data = 'analysis';
     session_name2 = '240119_LV002__1P_VO\run00_091453_Size_level2_Bino_Open - newsize';
     session_name = '240119_LV002__1P_VO';%Attention VO to change
 %    session_name2 = '240117_LV0016__1P_VO\run00_113731_Size_level2_no1stm_Bino_Open - newsize';
  %  session_name = '240117_LV0016__1P_VO';%Attention VO to change
    opts.fps=30;%Attention VO to change ==> run Behvaior file first 
   
    session_dir = fullfile(grand_location, raw_data, session_name2);%Attention VO to change
    analysis_folder = fullfile(grand_location, analysis_data);
    %opts.fps= 30;%Attention VO to change
   
   
    %% checks/Load if there is behaviour and/or alignment data ready
       if isfile(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'))
        opts = load(fullfile(analysis_folder, session_name, 'behaviour_imaging_synched.mat'));
        %VO if isfile(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'))

        %V0    atlas = load(fullfile(analysis_folder, session_name, '\registered_map_bothHS.mat'));
        else
        disp('No behavioral variables have been extracted!');
       end

      if isfile(fullfile(analysis_folder, session_name, '\registered_map.mat'))
        atlas = load(fullfile(analysis_folder, session_name, '\registered_map.mat'));

            opts.registered = atlas.registered;
            opts.region_acronyms = atlas.region_acronyms;
            outline = opts.registered;
            outline(find(opts.registered)) = 1;
            opts.outline = outline;
            opts.rectout = cropByBrainMask(opts.outline);
            %Attention check this carefully
            rectout_background = atlas.rectout_background;

            opts.outlineCrop =opts.outline(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
            %Attention may need to add back this %opts.outline_mapCrop =opts.outline_map(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
        else
            disp('No atlas aligned for this session yet, will proceed to original image frame sizes');
       end
     %% memmap for 1P data (crop if there is a registered map)
    mapping = tic;
    shapes = getStackShape(session_dir);
    if round(opts.fps) == 50
        opts.downsample = true;
    else
        opts.downsample = false;
    end
    if exist('opts', 'var')
        if isfield(opts, 'rectout')
            rectout = opts.rectout;
            im_shape = [round(rectout(4))+1, round(rectout(3))+1];
            shapes = [im_shape shapes(end)];
            if opts.downsample
                shapes(end) = ceil(shapes(end)/2);
            end
            stack = getMemoryMappedSession('shapes', shapes, 'session_dir', session_dir, 'rectout', opts.rectout, 'downsample', opts.downsample);
        end
    else
        stack = getMemoryMappedSession('shapes', shapes, 'session_dir', session_dir, 'downsample', opts.downsample);
    end
    end_time = toc(mapping);

    fprintf('Mapping took %f minutes \n', end_time/60)

    %% select background value and memmap for background 
    % VO need to create this later ? together with cortex map; ASK MG what
    % is it exactly ?

    % Attention to put it back when need the BW
%     if isfile(fullfile(analysis_folder, session_name, 'masks.mat'))
%         masks = load(fullfile(analysis_folder, session_name, 'masks.mat'));
%         rectout_background = masks.rectout_background;
%         BW = masks.BW;
%     end

    % load tif, average it, manually crop a small dark region of the image (outside of the brain, avoid corners of the image)
    if ~exist('rectout_background', 'var')
        tif_files = dir(fullfile(session_dir, '*.tif'));
        reference = tiffreadVolume(fullfile(tif_files(1).folder, tif_files(1).name));
        reference_avg = mean(reference, 3);
        reference_avg=(reference_avg-min(reference_avg(:)))./(max(reference_avg(:))-min(reference_avg(:)));
        figure
        imshow(reference_avg)
        impixelinfo;
        [cropped, rectout_background] = imcrop;
    end


    % create another memory map containing only the background (selected region from above cell) (runs in about 10-15 min min)
    mapping_background = tic;
    bg_shape = [round(rectout_background(4)), round(rectout_background(3))];
    shapes_background = [bg_shape shapes(end)];
    stack_background = getMemoryMappedSession('shapes', shapes_background, 'session_dir', session_dir, 'rectout', rectout_background, 'output_file', 'stack_background.dat', 'downsample', opts.downsample);
    end_time = toc(mapping_background);
    fprintf('Mapping background took %f minutes \n', end_time/60)
    
    %% filtering 
    %VO out foe now% inds = [1, size(stack.Data.frames , 3)];
    
     %VO out foe now% filter_start = tic;
     %VO out foe now% stack = rolling_shutter_2Dfft_filtering(stack, shapes, inds);
     %VO out foe now% filter_end = toc(filter_start);
     %VO out foe now% fprintf('FFT took %f minutes \n', filter_end/60)
    
    %% Background time series from stack, subtract background from brain stack, calculate f_zero (8th percentile) and apply dFF
    
    start_background = tic;
    background_signal = getBackgroundTimeseriesFromStack(stack_background);
    end_time = toc(start_background);
    fprintf('Extracting background timeseries took %f minutes \n', end_time/60)
    
    % subtract background from brain signal (takes abou 100 sec. Can be sped up by specifying sizeChunk as name-value input pair, default is 500)
    start_time = tic;
    stack = subtractBackgroundTimeseriesStack(stack, background_signal);
    end_time = toc(start_time);
    fprintf('Subtracting background timeseries took %f minutes \n', end_time/60)
    
    % calculate f_zero based on 8th percentile (takes about 40 sec. Can be sped up by specifying sizeChunk as name-value input pair, default is 500 - uses 60% of CPU here)
    % f_zero = calculateFZeroStack(stack);
    %
    start_time = tic;
    minutes_window_f0 = 1;
    if opts.downsample
        opts.fps = round(opts.fps/2);
        window_size = minutes_window_f0*60*round(opts.fps);
    else
        window_size = minutes_window_f0*60*round(opts.fps);
    end
    
    tic
    % f_zero = calculateFZeroStack(stack);
    % stack = applydFFStack(stack, f_zero);
    % stack = calculateMovingFZero(stack, 'window_size', window_size); % downsampled written down, test asap!
    stack = calculateMovingFZeroDownsampled(stack, 'window_size', window_size, 'downsample_factor', 5);
    toc
    end_time = toc(start_time);
    
    fprintf('dFF computation took %f minutes \n', end_time/60)


    % dFF = stack.Data.frames;
    %save(fullfile(analysis_folder, [session_name '.mat']), 'dFF', '-v7.3')
 %% saving dFF
  SavedFFtime = tic;%Attention VO change all of this as timetoprocess. so cansave it at the end 
    dFF = stack.Data.frames;
    save(fullfile(analysis_folder, [session_name '\dFF.mat']), 'dFF', '-v7.3') %Attention VO need to be change save in analysis folder
    end_time = toc(SavedFFtime);
    fprintf('saving dFF mat took %f minutes \n', end_time/60)


%% saving ROI from Stack 

ComputeSaveROI = tic;%Attention VO change all of this as timetoprocess. so cansave it at the end    
ROI_mat = getROIFromStack(dFF, opts)
save(fullfile(analysis_folder, ['\' session_name '\ROI' '.mat']), 'ROI_mat', '-v7.3') %Attention VO need to be change save in analysis folder
end_time = toc(ComputeSaveROI);
fprintf('Compute and saving ROI mat took %f minutes \n', end_time/60)



%% From here different from MG loading my Behavior variable 
  

 SessName='240119_LV002__1P_VO'
 RunName='run00_091453_Size_level2_Bino_Open'

%RunName = 'run00_113731_Size_level2_no1stm_Bino_Open - newsize';
%SessName = '240117_LV0016__1P_VO';%At
%Restrict_Trialnumber=[1:400] ;

TimeOfInterest=[-1000 1500];
F0bin=[-150 -50];
optionfig=1;%need to be 1 for the 1st time running
folderdpcomputer=['E:\data'];  
tmp=dir(['E:\data\1photon\raw\',SessName,'\',RunName,'*']); % just because Batch can't read space !!
RunName=tmp.name;
optionsavetrial=0;
   
            %% %%%%%%%%%%%%%%%%%%%%%    
            val.SessName=SessName;
            val.RunName=RunName; 
            %tmpval.TimeOfInterest=TimeOfInterest;
            % can use exp_tye as a TimeOfInterest option or checker?
            %val.F0bin=F0bin;% for now give the value but may be better to choose half of the quiet period?
            %optionfig=1;
            %val.optionFo=optionFo;
            %export_pdf_video=1;
            val.folderdpcomputer=folderdpcomputer;
            val.outputFolderName='TrialbyTrial';
            
            %% Load log  file & camlog & Behavior(from script Wheel_Task_Behavior_script)
            
            BehData=load([val.folderdpcomputer,'\analysis\',val.SessName,'\DC_task_data.mat']);
            %X=load([val.folderdpcomputer,'\analysis\',val.SessName,'\DC_task_data.mat']); %% NEED TO FIX!
            LogData=load([val.folderdpcomputer,'\analysis\',val.SessName,'\DC_log.mat']);        
            Beh=BehData.data.trial_data.records;
            log=LogData.data.exp_log;%self.parent.DAQ.data.exp_log;
            
            %% Load camlog tif information in camlog file ! 
            %%Load camlog log information from stimlog file (from DC_log) 
            camLog_times = log.cam3(:,2); %camLog_times = log.cam3(:,3); % cam pulses logged on Arduino - can we match these to recorded frames?from riglog_(the one with cam time) Attemntion took received
            %Attention before in Ben code=Arduino time NEED To be change later !!!screen_times=log.screen(:,3); 
            nLogFrames = length(camLog_times);            
            val.timeof1frame=mean(diff(camLog_times));
            %val.Bin_TimeOfInterest=[val.TimeOfInterest(1):val.timeof1frame:val.TimeOfInterest(2)];
            %min_nFrames_repeat=size(val.Bin_TimeOfInterest,2)-1;
            %val.binFo=find(InIntervals(val.Bin_TimeOfInterest,val.F0bin));
            %val.Bin_TimeOfInterest(binFo)
            %if 0
            
            %% All of this juzt to correct rec and log frame!!
             Tif_folder=[val.folderdpcomputer,'\1photon\raw\',val.SessName,'\',val.RunName];
             [list, nFiles] = core.scan_folder(Tif_folder,'camlog');
             camlog=code2p.thirdparty.labcams.parseCamLog(list(1).name);
             camRec_times = camlog.timestamp/1e1; % in 10ths of microseconds
             nRecFrames = length(camRec_times); % so we don't
             
             val.diffRigCamframe=nLogFrames-nRecFrames;
                      
               % figure;subplot(2,2,1);cla;hold on;  plot(camRec_times,ones(size(camRec_times))-.1,'.')
               % plot(camLog_times,ones(size(camLog_times)),'.');set(gca,'xlim',[0 15000],'ylim',[.7 1.15])
               %       subplot(2,2,2);cla;hold on;  plot(camRec_times,ones(size(camRec_times))-.1,'.')
               % plot(camLog_times,ones(size(camLog_times)),'.');xlim([max(camLog_times)-20000 max(camLog_times)+20000]);ylim([.7 1.15]);
               %       subplot(2,1,2);cla;hold on;plot(diff(camLog_times));plot(-diff(camRec_times));set(gca,'xlim',[0 10000],'ylim',[-250 250])              
                %%we should not have misses in log since we correct for these              
           % end
            
            %%%% NEED TO FIX! how to solve discrepancies between #frames recorded and logged? 
            if nRecFrames<nLogFrames
                warning(sprintf('%d imge frame(s) not recorded',val.diffRigCamframe));
                warning(sprintf('%d shift number in camlog',sum(diff(camlog.frame_id)~=1)));
            elseif nRecFrames>nLogFrames
                warning(sprintf('%d recorded frame(s) not logged',nRecFrames-nLogFrames))
                % removing first or last, which one makes sense?
                camRec_times(nLogFrames+1:end)=[]; % removing last recorded frame
                nRecFrames = length(camRec_times); % update length
                if nRecFrames==nLogFrames
                    warning('ok now')
                end
            elseif nRecFrames==nLogFrames
                warning(sprintf('%d imge frame(s) not recorded OK !' ,val.diffRigCamframe));
            end  

            val.timeof1frameRestrict=mean(diff(camLog_times(1:(size(camLog_times,1)/2))));
         
            %% Handle stim event (screen events from rig vs.stim log to correct the data shift) for matching timelines between screen and vstim
            % VO Attention I don't do this anymore I don't correct for shift because shift so far are consant  
            Ind_Trials_Epochs={};          
            %%TO Change in function of session type Define trial end start by using beginning of quiet state            
            Ind_Trials_Epochs.quietstate(:,1)=log.stateMachine(ismember(log.stateMachine(:,4:5),[1 0],'rows'),2);
            Ind_Trials_Epochs.quietstate(:,2)=[Ind_Trials_Epochs.quietstate(2:end,1);log.stateMachine(end,2)];
            Ind_Trials_Epochs.SMcueonset_time=[Beh.trial_start_abs]';
            Ind_Trials_Epochs.trial_nr=[Beh.trial_nr]';
            %take out last trial if there is no cue onset 
            [~,tmp,~]=InIntervals(Ind_Trials_Epochs.SMcueonset_time,Ind_Trials_Epochs.quietstate,'mode','fast');
            Ind_Trials_Epochs.quietstate=Ind_Trials_Epochs.quietstate(tmp,:);
            
            Vstim=log.vstim;
            stim_times=Vstim(:,ismember(log.vlog_headers,'presentTime'))*1000; %from stimlog to give Stim ID 
            stim_times_corrected=stim_times;  % finally  I don't correct because just for stim ID 
            %If need to add time shift at some point   
            val.Fixoffset_Beh_RigLog=0;% I prefer keep the 0 as state machine because define also the wheel mvt !!! if want to move to screen onset =37; 
                                       %again choose to not shift the data(because will be less than 1 binshift BUT may be really important for 2P!!)                           
            Ind_Trials_Epochs.quietstate_corrected=Ind_Trials_Epochs.quietstate+ val.Fixoffset_Beh_RigLog ;   

            
%% Write a check-up figure here ? (Merge from previous code and new one?) 
%% To do save all variable necessary for next script in opt ? framerate / crop / time allign if necessary?


%% %%%%%%%%%%%%%%%%%%%%%% This can be move to another script ? %%%%%%%%%%%%%%%%%
 %% trick to modiif Allign Atlas 

          
            

            
            
            
            opts.registered = atlas.registered;
            opts.region_acronyms = atlas.region_acronyms;
            outline = opts.registered;
            outline(find(opts.registered)) = 1;
            opts.outline = outline;
            opts.rectout = cropByBrainMask(opts.outline);
            %Attention check this carefully
           % rectout_background = atlas.rectout_background;

            outline_map = round(diff(opts.registered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
       % outline_map2(512,512) = 1;
        opts.outline_map = outline_map2;



      opts.outlineCrop =opts.outline(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
      opts.outline_mapCrop =opts.outline_map(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
    
        atlasnew = load(fullfile(analysis_folder, session_name, '\registerednew_map.mat'));
            opts.registerednew = atlasnew.registered;
            opts.oldregistered = opts.registered;
            

            x=opts.registerednew;
            x(opts.registered==0)=0;
            opts.registerednew=x;
            opts.registered=opts.registerednew;

         outline = opts.registered;
         outline(find(opts.registered)) = 1;
         opts.outline = outline;

        outline_map = round(diff(opts.registered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
       % outline_map2(512,512) = 1;
        opts.outline_map = outline_map2;


      opts.outlineCrop =opts.outline(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
      opts.outline_mapCrop =opts.outline_map(round(opts.rectout(2)):round(opts.rectout(2)+opts.rectout(4)), round(opts.rectout(1)):round(opts.rectout(1)+opts.rectout(3)));
      
% 
% 
% ComputeSaveROI = tic;%Attention VO change all of this as timetoprocess. so cansave it at the end    
% ROI_mat = getROIFromStack(dFF, opts)
% save(fullfile(analysis_folder, ['\' session_name '\NewROI' '.mat']), 'ROI_mat', '-v7.3') %Attention VO need to be change save in analysis folder
% end_time = toc(ComputeSaveROI);
% fprintf('Compute and saving ROI mat took %f minutes \n', end_time/60)


            %opts.registered=opts.registerednew;


%             opts.registered = atlas.registered;
%             opts.region_acronyms = atlas.region_acronyms;
%             outline = opts.registered;
%             outline(find(opts.registered)) = 1;
%             opts.outline = outline;
%             opts.rectout = cropByBrainMask(opts.outline);
%             %Attention check this carefully
%             rectout_background = atlas.rectout_background;

%% Can change this to a script ?

Figure_File_names='E:\data\user\virginie\analysis\Figure\Widefield\'; 
save_plot=0;

%% Made trialtype vector
%1.Made trialtype vector
Beh=load('E:\data\analysis\240119_LV002__1P_VO\DC_task_data');Beh=Beh.data; RecHemi='L';
%Beh=load('E:\data\analysis\240117_LV0016__1P_VO\DC_task_data');Beh=Beh.data; RecHemi='R'; Restrict_Trialnumber=[1:300];


%Beh.trial_data.records=Beh.trial_data.records(:,Restrict_Trialnumber);


ByTrialType={};
MainVector=[Beh.trial_data.records.stim_contrast_vector];
MainVector=([MainVector([1:2:(length(MainVector)-1)]);MainVector(([2:2:(length(MainVector))]))]');
DisVector=[Beh.trial_data.records.spatial_frequency];
DisVector=([DisVector([1:2:(length(DisVector)-1)]);DisVector(([2:2:(length(DisVector))]))]');
RewVector=[Beh.trial_data.records.correct_response];
ByTrialType.Vector=[RewVector',MainVector,DisVector];

if  RecHemi=='R';x=ByTrialType.Vector;ByTrialType.Vector(:,3)=x(:,2);ByTrialType.Vector(:,2)=x(:,3);ByTrialType.Vector(:,4)=x(:,5);ByTrialType.Vector(:,5)=x(:,4); end 

%ByTrialType.Vector=ByTrialType.Vector(Restrict_Trialnumber,:)

[ByTrialType.List,~,ByTrialType.Occurence]=unique(ByTrialType.Vector,'rows');
ByTrialType.nbroftrial=Accumulate(ByTrialType.Occurence);


%% Load dFF
              LoadFFtime = tic;
    load('E:\data\analysis\240119_LV002__1P_VO_downFactor5.mat')
    timetoprocess.LoadFFtime = toc(LoadFFtime);
    fprintf('loading dFF mat took %f minutes \n', timetoprocess.LoadFFtime/60)

 %% Load ROI

     LoadROi = tic;
    load('E:\data\analysis\240119_LV002__1P_VO\NewROI.mat')
    % load('E:\data\analysis\240119_LV002__1P_VO\ROI.mat')
    timetoprocess.LoadFFtime = toc(LoadROi);
    fprintf('loading Roi mat took %f minutes \n', timetoprocess.LoadFFtime/60)

%% Check up figure ROI histogramm
figure;
for i=1:size(opts.region_acronyms,2)
tmp=squeeze(ROI_mat(i,:));
subplot(6,6,i);hist(tmp,100);title(opts.region_acronyms{i});
end 

if save_plot==1;Figure_names=[session_name,'_RoiHistN'];
    Save_the_figure2(Figure_names,Figure_File_names,1);
end

%% Compute ROI by trial
TimeToAllign=[Beh.trial_data.records.trial_start_abs]';
TimeAroundCue=[500 2000];
FrameRate=1/val.timeof1frameRestrict;
%%Bin0=??;%camLog_times;
Restrict_Trialnumber=[1:size(TimeToAllign,1)]; 

[ROI_ResdtrictTime,ROI_FrametypeAllignCode,ROI_Frametime_AllignonfirstEvent] = RestrictToSelectedTrials_AllignonMultipleEpochs(ROI_mat,camLog_times, TimeToAllign,TimeAroundCue,FrameRate,Restrict_Trialnumber);

CueOnset_Bin=find(ismember(ROI_FrametypeAllignCode,[1,1],'rows'));
CueOnset_Time=ROI_Frametime_AllignonfirstEvent(find(ismember(ROI_FrametypeAllignCode,[1,1],'rows')));
%% Compute zscore for Roi
ROI_ResdtrictTime_zscore = Zscore3Dor4DdFFTrialType(ROI_ResdtrictTime,'option_roi',1);

%% figure plot ColorMap by trial 

for ii_tmp=[1,2]
figure;
for i=1:size(opts.region_acronyms,2)
      switch ii_tmp;
        case 1 
 tmp=squeeze(ROI_ResdtrictTime(i,:,:));
 Tit1='-dFF-';

         case 2
 tmp=squeeze(ROI_ResdtrictTime_zscore(i,:,:));
 Tit1='-zscore-';
      end 
subplot(6,6,i);
PlotColorMap(tmp','x',ROI_Frametime_AllignonfirstEvent);title(opts.region_acronyms{i});
xline(CueOnset_Time);
end
if save_plot==1;Figure_names=[session_name,'_RoiPlot_ColorMapN',Tit1];
Save_the_figure2(Figure_names,Figure_File_names,1);
end 

end 

%% To mabe better 

figure;
subplot(2,2,1);
plot(ROI_Frametime_AllignonfirstEvent,squeeze(nanmean(ROI_ResdtrictTime,3)))
xline(CueOnset_Time); 
subplot(2,2,2);
plot(ROI_Frametime_AllignonfirstEvent,squeeze(nanmean(ROI_ResdtrictTime_zscore,3)))
xline(CueOnset_Time); 
legend(opts.region_acronyms)


Restrict_TrialTime=[-200 300];
Restrict_TrialTime_Bin=InIntervals(ROI_Frametime_AllignonfirstEvent,Restrict_TrialTime);

subplot(2,2,3);
plot(ROI_Frametime_AllignonfirstEvent(Restrict_TrialTime_Bin),squeeze(nanmean(ROI_ResdtrictTime(:,Restrict_TrialTime_Bin,:),3)))
xline(CueOnset_Time); 
subplot(2,2,4);
plot(ROI_Frametime_AllignonfirstEvent(Restrict_TrialTime_Bin),squeeze(nanmean(ROI_ResdtrictTime_zscore(:,Restrict_TrialTime_Bin,:),3)))
xline(CueOnset_Time); 
legend(opts.region_acronyms)


if save_plot==1;Figure_names=[session_name,'_RoiPlot_LineN'];
Save_the_figure2(Figure_names,Figure_File_names,1);
end

%% Write MonteCerlo here? TO DO Add rectangle when significant
Restrict_TrialTime=[-200 300];
%Restrict_TrialTime=[-100 400];
Restrict_TrialTime_Bin=InIntervals(ROI_Frametime_AllignonfirstEvent,Restrict_TrialTime);
MB_ROI.p_values=[];
ROI_selection=opts.region_acronyms;
 MP_ROI.compareName={};
 
for ii_tmp=1;%[1:2}; % for simple Roi=1 // For zscore=2!

for iCase=[1:7];%Tit0='Compare_Beh';[1:7];
%save_plot=1;
%Average_Bin_Time=100;
%sm=2;
%for opts_AVGBin=0;%[0 1];%1;%

%figure;
%i_plot=0;
for i_tmp=iCase;
switch i_tmp
case 1 %Comparison correct vs.Incorret 1stim (stim on contra side)
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
Tit='Correct vs.Incorret 1stimContra';
%tmp_saveName=
case 2 %Comparison correct vs.Incorret 1stim (stim on Ipsi side)
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
Tit='Correct vs.Incorret 1stimIpsi';
%tmp_saveName=
case 3
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
%tmp_saveName=
Tit='Correct vs.Incorret 2stim';
case 4
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
%tmp_saveName=
Tit='Contra vs.Ipsi 2stim';
% case 4 %Comparison correct vs.Incorret Easy and hard trial
%i_trialtypelist=find(TrialType.List(:,1)==1 & (TrialType.List(:,2)>0 & TrialType.List(:,3)>0));
%tmp_saveName=
case 5
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
%tmp_saveName=
Tit='2stim vs.1stim';
case 6
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32);
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5);
%tmp_saveName=
Tit='Big vs.Small';
case 7
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(32-15.5));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(22-15.5)| abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(32-22));
%tmp_saveName=
Tit='Easy vs.Diff ';
case 8
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32 & ByTrialType.Vector(:,3)==15.5);
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32 & ByTrialType.Vector(:,3)==22);
%tmp_saveName=
%Tit=[num2str(ByTrialType.Vector(i_trialtypelistCorrect,1:3)),'vs.',num2str(ByTrialType.Vector(i_trialtypelistInCorrect,1:3))];
case 9
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5 & ByTrialType.Vector(:,3)==32);
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5 & ByTrialType.Vector(:,3)==22);
%Tit=[num2str(ByTrialType.List(i_trialtypelistCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3)),'-n(',num2str(ByTrialType.nbroftrial(i_trialtypelistCorrect)),'-',num2str(ByTrialType.nbroftrial(i_trialtypelistInCorrect)),')'];

end

fig=figure('Name',Tit);
%figure
for i=1:size(opts.region_acronyms,2)

    switch ii_tmp;
        case 1 
 tmp_roi=squeeze(ROI_ResdtrictTime(i,Restrict_TrialTime_Bin,:));
 Tit1='-dFF-';

         case 2
 tmp_roi=squeeze(permROI_ResdtrictTimedFFzscore(i,Restrict_TrialTime_Bin,:));
 Tit1='-zscore-';
    end 
    MP_ROI.compareName{i_tmp} = Tit;
 subplot(6,6,i);
tmp_RoiCorrect =tmp_roi(:,i_trialtypelistCorrect);
tmp_RoiInCorrect =tmp_roi(:,i_trialtypelistInCorrect);

[h,stats] =CompareDistributionsNew(tmp_RoiCorrect',tmp_RoiInCorrect');
hold on;semplot(ROI_Frametime_AllignonfirstEvent(Restrict_TrialTime_Bin),tmp_RoiCorrect','r');semplot(ROI_Frametime_AllignonfirstEvent(Restrict_TrialTime_Bin),tmp_RoiInCorrect','b');
MB_ROI.p_values(i_tmp, i) = h;
title(opts.region_acronyms{i}); 
if h==1;title([opts.region_acronyms{i},'(*)']);end

end


if save_plot==1;Figure_names=[session_name,'_ROi_ComparisonN-',Tit,Tit1];
Save_the_figure2(Figure_names,Figure_File_names,1);
end

end
end
end 

figure;
 for i_condi = 1:size(MB_ROI.p_values,1)
subplot(3,3,i_condi);plotAUC2(opts, ROI_selection,  MB_ROI.p_values(i_condi,:), MP_ROI.compareName{i_condi});
%clim([-2 2]);
clim([-0.5 1.5]);colma=colormap(gray);colma=flip(colma);colormap(colma);
 end 
 if save_plot==1;Figure_names=[session_name,'_StatMBN_Map'];
Save_the_figure2(Figure_names,Figure_File_names,1);
end
%% AUC computation from MG

n_permutations=1000;
Restrict_TrialTime=[120 250];
%Restrict_TrialTime=[250 350];
Restrict_TrialTime_Bin=InIntervals(ROI_Frametime_AllignonfirstEvent,Restrict_TrialTime);
ROI_selection=opts.region_acronyms;

AUC_ROI.val=[];
AUC_ROI.compareName={};
AUC_ROI.permval=[];
AUC_ROI.p_values=[];
AUC_ROI.z=[];

iCase=[1:7];
 for roi = 1:size(ROI_selection,2)
            try
           for i_tmp=iCase;
          switch i_tmp
case 1 %Comparison correct vs.Incorret 1stim (stim on contra side)
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
Tit='Correct vs.Incorret 1stimContra';
%tmp_saveName=
case 2 %Comparison correct vs.Incorret 1stim (stim on Ipsi side)
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
Tit='Correct vs.Incorret 1stimIpsi';
%tmp_saveName=
case 3
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==0 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
%tmp_saveName=
Tit='Correct vs.Incorret 2stim';
case 4
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)==0 & ByTrialType.Vector(:,3)>0));
%tmp_saveName=
Tit='Contra vs.Ipsi 2stim';
% case 4 %Comparison correct vs.Incorret Easy and hard trial
%i_trialtypelist=find(TrialType.List(:,1)==1 & (TrialType.List(:,2)>0 & TrialType.List(:,3)>0));
%tmp_saveName=
case 5
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==0));
%tmp_saveName=
Tit='2stim vs.1stim';
case 6
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32);
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5);
%tmp_saveName=
Tit='Big vs.Small';
case 7
i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(32-15.5));
i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(22-15.5)| abs(ByTrialType.Vector(:,2)-ByTrialType.Vector(:,3))==(32-22));
%tmp_saveName=
Tit='Easy vs.Diff ';
% case 8
% i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32 & ByTrialType.Vector(:,3)==15.5);
% i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==32 & ByTrialType.Vector(:,3)==22);
% %tmp_saveName=
% %Tit=[num2str(ByTrialType.Vector(i_trialtypelistCorrect,1:3)),'vs.',num2str(ByTrialType.Vector(i_trialtypelistInCorrect,1:3))];
% case 9
% i_trialtypelistCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5 & ByTrialType.Vector(:,3)==32);
% i_trialtypelistInCorrect=find(ByTrialType.Vector(:,1)==1 & ByTrialType.Vector(:,2)==15.5 & ByTrialType.Vector(:,3)==22);
% %Tit=[num2str(ByTrialType.List(i_trialtypelistCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3)),'-n(',num2str(ByTrialType.nbroftrial(i_trialtypelistCorrect)),'-',num2str(ByTrialType.nbroftrial(i_trialtypelistInCorrect)),')'];

end

                roi_condition1=ROI_ResdtrictTime(:,Restrict_TrialTime_Bin,i_trialtypelistCorrect);
                roi_condition2=ROI_ResdtrictTime(:,Restrict_TrialTime_Bin,i_trialtypelistInCorrect);
                roi_condition1=permute(roi_condition1,[3 1 2]);
                roi_condition2=permute(roi_condition2,[3 1 2]);
                
                AUC_ROI.val(i_tmp, roi) = AUC_ROI_dFF_mean(opts, ROI_selection{roi},  roi_condition1, roi_condition2);
                AUC_ROI.compareName{i_tmp} = Tit;
                
                for permutation_i = 1:n_permutations
                    [permcondition1, permcondition2] = permute_condition_dff(roi_condition1,  roi_condition2);
                    AUC_ROI.permval(permutation_i,i_tmp, roi)= AUC_ROI_dFF_mean(opts, ROI_selection{roi},permcondition1, permcondition2);
                end 

                %calcul p & z
            permutation_auc = squeeze(AUC_ROI.permval(:,i_tmp, roi));
            observed_auc = AUC_ROI.val(i_tmp, roi);
            AUC_ROI.p_values(i_tmp, roi) = (sum(abs(permutation_auc - mean(permutation_auc)) >= abs(observed_auc - mean(permutation_auc))) + 1) / (n_permutations + 1);
            AUC_ROI.z(i_tmp, roi) = (observed_auc - mean(permutation_auc))./std(permutation_auc);

                % VO TO DO correct p

           end 
            end
 end 

% figure;subplot(2,2,1); PlotColorMap((AUC_ROI.z));
% yticklabels(AUC_ROI.compareName)
% xticks(1:size(ROI_selection,2)); xticklabels(ROI_selection);colorbar;clim([-2 2])
% map = colormap_BlueWhiteRed(); colormap(map);colorbar
% subplot(2,2,2); PlotColorMap((AUC_ROI.p_values<0.05));%clim([-2 2])
% yticklabels(AUC_ROI.compareName)
% xticks(1:size(ROI_selection,2)); xticklabels(ROI_selection);colorbar
% %colormap(gray);

figure;
 for i_condi = 1:size(AUC_ROI.val,1)
subplot(3,3,i_condi);plotAUC2(opts, ROI_selection,  AUC_ROI.z(i_condi,:), AUC_ROI.compareName{i_condi});
clim([-1.5 1.5]);%colma=colormap(gray);colma=flip(colma);colormap(colma);
map = colormap_BlueWhiteRed(); colormap(map);
 end 
 if save_plot==1;Figure_names=[session_name,'_AUCzRoi_Map'];
Save_the_figure2(Figure_names,Figure_File_names,1);
end

figure;
 for i_condi = 1:size(AUC_ROI.val,1)
subplot(3,3,i_condi);plotAUC2(opts, ROI_selection,  AUC_ROI.p_values(i_condi,:)<0.05, AUC_ROI.compareName{i_condi});
clim([-0.5 1.5]);colma=colormap(gray);colma=flip(colma);colormap(colma);
 end 
  if save_plot==1;Figure_names=[session_name,'_AUCpRoi_Map'];
Save_the_figure2(Figure_names,Figure_File_names,1);
end
%map = colormap_BlueWhiteRed(); colormap(map);
   %% Organise dFF in trial allign on Cue onset 

TimeToAllign=[Beh.trial_data.records.trial_start_abs]';
TimeAroundCue=[200 300];
FrameRate=1/val.timeof1frameRestrict;
%%Bin0=??;
Restrict_Trialnumber=[1:size(TimeToAllign,1)]; 
%camLog_times;

[dFF_ResdtrictTime,FrametypeAllignCode,Frametime_AllignonfirstEvent] = RestrictToSelectedTrials_AllignonMultipleEpochs(dFF,camLog_times, TimeToAllign,TimeAroundCue,FrameRate,Restrict_Trialnumber);

            %% Intermediate step may be useless 

%     SavedFFtimeRes = tic;%Attention VO change all of this as timetoprocess. so cansave it at the end 
%     %dFF = stack.Data.frames;
%     save(fullfile(analysis_folder, [session_name 'RestricttrialTime' '.mat']), 'dFF_ResdtrictTime', '-v7.3') %Attention VO need to be change save in analysis folder
%     end_time = toc(SavedFFtimeRes);
%     fprintf('saving dFFRestrict mat took %f minutes \n', end_time/60)

%% Average activity by TrialType 

BytrialType.dFF=[];
%1.Made average 1P by trialtype
for i=1:size(ByTrialType.List,1);
BytrialType.dFF(i,:,:,:)=nanmean(dFF_ResdtrictTime(:,:,:,ByTrialType.Occurence==i),4);
end

%% zscore the data 
BytrialType.dFFzscore = Zscore3Dor4DdFFTrialType(BytrialType.dFF);


%% Plot all Individual trialtype
Tit5=[];

Restrict_TrialTime=[-50 250];
Restrict_TrialTime_Bin=InIntervals(Frametime_AllignonfirstEvent,Restrict_TrialTime);
Restrict_TrialTime_Bin=find(Restrict_TrialTime_Bin);
%Restrict_Bin=[10:30];

BinZeros=find(FrametypeAllignCode(FrametypeAllignCode(:,1)==1,2)==1);
BinZeros=BinZeros-Restrict_TrialTime_Bin(1)+1;
BinTime=round(1/FrameRate);
Tit4=['B',num2str(BinZeros),'-BT',num2str(BinTime),'-nB',num2str(length(Restrict_TrialTime_Bin))];

save_plot=1;
%Average_Bin_Time=100;
sm=2;
for opts_AVGBin=0;%1;%
for ii_tmp=[1 2];%1;%2%;%:;1:3;
for i_tmp=3:4;%:4;
    
    switch i_tmp
        case 1
i_trialtypelist=find(ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)==0 | ByTrialType.List(:,3)==0));
Tit2='Incorrect-1stim';
%tmp_saveName=
         case 2
 i_trialtypelist=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)==0 | ByTrialType.List(:,3)==0));
 %tmp_saveName=
 Tit2='Correct-1stim';
         case 3
 i_trialtypelist=find(ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
 %tmp_saveName=
 Tit2='Incorrect-2stim';
         case 4
 i_trialtypelist=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
 %tmp_saveName=
 Tit2='Correct-2stim';
    end 
    
figure;
i_plot=0;
for i=i_trialtypelist';
    i_plot=i_plot+1;
    switch ii_tmp;
        case 1 
 tmp_dFF =squeeze(BytrialType.dFF(i,:,:,Restrict_TrialTime_Bin));%Attention no restriction in normal mode!!!
 Tit1='-dFF-';%tmp_clim=[-0.02 0.02];
 tmp_clim=[0 0.08];
         case 2
 tmp_dFF =squeeze(BytrialType.dFFzscore(i,:,:,Restrict_TrialTime_Bin));
 Tit1='-zscore-';tmp_clim=[-1 1];
 
% tmp_dFF =squeeze(BytrialType.dFF(i,:,:,:));
% Tit1='-dFF-';tmp_clim=[-0.02 0.02];
%         case 2
% tmp_dFF =squeeze(BytrialType.zscore(i,:,:,:));
% Tit1='-zscore-';tmp_clim=[-2 2];
%         case 3
% tmp_dFF =squeeze(BytrialType.Pca(i,:,:,:));
% Tit1='-Pca-';tmp_clim=[-2 2];
% %tmp_dFF =zscore PCA            
    end
%      if opts_AVGBin ==1;
%          Tit3='AVG every108ms';
% tmp_Val=[];
% tmp_Val(1,:,:,:)=tmp_dFF;         
% tmp_Val_AVG= Average_timeBin(tmp_Val,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe);
%      BinCue=Bin0/(round(Average_Bin_Time/AllTrials_MultipleEpochs.tmp_time_byframe));
% tmp_Val=tmp_Val_AVG.Val;   
% tmp_dFF=squeeze(tmp_Val);
%    else 
%      BinCue=Bin0;
%      Tit3='allbin35ms';
%    end
    
%tmp_dFF = permute(tmp_dFF, [2,3,1]);    
    
%Tit=[num2str(ByTrialType.List(i,:)),'n=',num2str(ByTrialType.nbroftrial(i))];
Tit=['R(',num2str(ByTrialType.List(i,1)),')-Main(',num2str(ByTrialType.List(i,2)),'-',num2str(ByTrialType.List(i,3)),')-Dis(',num2str(ByTrialType.List(i,4)),'-',num2str(ByTrialType.List(i,5)),')-n=',num2str(ByTrialType.nbroftrial(i))];
subplot(size(i_trialtypelist,1),1,i_plot);
%Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_map,opts.outline, [Tit1,Tit2],BinCue,sm)
%Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_map,opts.outline, [Tit,Tit1,Tit3],[],sm)
Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit1,Tit4],[],sm);

%plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit,1);
clim([tmp_clim(1) tmp_clim(2)]);

 %Tit5='colbone'; colormap(bone);%colormap bone;;cmap = flip(bone)

end
if save_plot==1;
 
%Figure_names=[opts.session(1:13),'Timeline_ByTrialType_NewdFF',Tit1,Tit3,Tit2];
Figure_names=[session_name,'_Timeline_ByTrialType_NewdFF2-',Tit1,Tit2,Tit4,Tit5];
Save_the_figure2(Figure_names,Figure_File_names,1);
end
end
end
%Index = find(contains(TypeTrialMatrix.name,'NonRew-All'))
end

%close all;


%% Plot Comparison


save_plot=1;
%Average_Bin_Time=100;
sm=2;

for opts_AVGBin=0;%[0 1];%1;%
for ii_tmp=[1 2];%
for iii_tmp=1:3;%[1,2]
switch iii_tmp
case 1; iCase=[1,2,3];Tit0='Compare_Beh';
case 2; iCase=[4:6];Tit0='Compare_Vis';
case 3; iCase=[7:9];Tit0='Compare_EasyDiff';
case 4; iCase=[10:12];Tit0='Compare_1stim2stim';   
end
%
figure;
i_plot=0;
for i_tmp=iCase;
switch i_tmp
case 1 %Comparison correct vs.Incorret 1stim (stim on contra side)
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)==0));
Tit='Comparison correct vs.Incorret 1stim (stim on contra side)';
%tmp_saveName=
case 2 %Comparison correct vs.Incorret 1stim (stim on Ipsi side)
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)==0 & ByTrialType.List(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)==0 & ByTrialType.List(:,3)>0));
Tit='Comparison correct vs.Incorret 1stim (stim on Ipsi side)';
%tmp_saveName=
case 3
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
%tmp_saveName=
Tit='Comparison correct vs.Incorret 2stim';
case 4
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)==0));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)==0 & ByTrialType.List(:,3)>0));
%tmp_saveName=
Tit='Comparison Contra vs.Ipsi 2stim';
% case 4 %Comparison correct vs.Incorret Easy and hard trial
%i_trialtypelist=find(TrialType.List(:,1)==1 & (TrialType.List(:,2)>0 & TrialType.List(:,3)>0));
%tmp_saveName=
case 5
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)==0));
%tmp_saveName=
Tit='Comparison 2stim vs.1stim';
case 6
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5);
%tmp_saveName=
Tit='Comparison Big vs.Small';
case 7
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & abs(ByTrialType.List(:,2)-ByTrialType.List(:,3))==(32-15.5));
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & abs(ByTrialType.List(:,2)-ByTrialType.List(:,3))==(22-15.5)| abs(ByTrialType.List(:,2)-ByTrialType.List(:,3))==(32-22));
%tmp_saveName=
Tit='Comparison Easy vs.Diff ';
case 8
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32 & ByTrialType.List(:,3)==15.5);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32 & ByTrialType.List(:,3)==22);
%tmp_saveName=
%Tit=[num2str(ByTrialType.List(i_trialtypelistCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3))];
tmp_tit=['R(',num2str(ByTrialType.List(i_trialtypelistCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistCorrect,5)),')'];
tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
Tit=[tmp_tit,'vs.',tmp_tit2,'-n(',num2str(ByTrialType.nbroftrial(i_trialtypelistCorrect)),'-',num2str(ByTrialType.nbroftrial(i_trialtypelistInCorrect)),')'];
case 9
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5 & ByTrialType.List(:,3)==32);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5 & ByTrialType.List(:,3)==22);
%tmp_saveName=
tmp_tit=['R(',num2str(ByTrialType.List(i_trialtypelistCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistCorrect,5)),')'];
tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
Tit=[tmp_tit,'vs.',tmp_tit2,'-n(',num2str(ByTrialType.nbroftrial(i_trialtypelistCorrect)),'-',num2str(ByTrialType.nbroftrial(i_trialtypelistInCorrect)),')'];

case 10
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32 & ByTrialType.List(:,3)>0);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32 & ByTrialType.List(:,3)==0);
%tmp_saveName=
%Tit=[num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3))];
tmp_tit=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'->0',')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];

%tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
Tit=['Comparison 2stim vs.1stim (BigStim) ',tmp_tit,'vs.',tmp_tit2,'-n(',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistCorrect))),'-',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistInCorrect))),')'];

case 11
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==22 & ByTrialType.List(:,3)>0);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==22 & ByTrialType.List(:,3)==0);
%tmp_saveName=
%Tit=[num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3))];
tmp_tit=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'->0',')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];

%tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
Tit=['Comparison 2stim vs.1stim (MidStim) ',tmp_tit,'vs.',tmp_tit2,'-n(',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistCorrect))),'-',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistInCorrect))),')'];
case 12
i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5 & ByTrialType.List(:,3)>0);
i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5 & ByTrialType.List(:,3)==0);
%tmp_saveName=
%Tit=[num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3)),'vs.',num2str(ByTrialType.List(i_trialtypelistInCorrect,1:3))];
tmp_tit=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'->0',')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];

%tmp_tit2=['R(',num2str(ByTrialType.List(i_trialtypelistInCorrect,1)),')-Main(',num2str(ByTrialType.List(i_trialtypelistInCorrect,2)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,3)),')-Dis(',num2str(ByTrialType.List(i_trialtypelistInCorrect,4)),'-',num2str(ByTrialType.List(i_trialtypelistInCorrect,5)),')'];
Tit=['Comparison 2stim vs.1stim (SmallStim) ',tmp_tit,'vs.',tmp_tit2,'-n(',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistCorrect))),'-',num2str(sum(ByTrialType.nbroftrial(i_trialtypelistInCorrect))),')'];


%       case 8
%i_trialtypelistCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==32);
%i_trialtypelistInCorrect=find(ByTrialType.List(:,1)==1 & ByTrialType.List(:,2)==15.5);
%tmp_saveName=
%Tit='Comparison Big vs.Small';
end
%%for i=i_trialtypelist';

switch ii_tmp;
case 1
tmp_dFF =BytrialType.dFF(:,:,:,Restrict_TrialTime_Bin);
Tit2='-DFF';tmp_clim=[-0.017 0.017];%tmp_clim=[-0.01 0.01];tmp_clim=[-0.02 0.02];
 %Tit1='-dFF-';%
 case 2
% tmp_dFF =BytrialType.zscore; Tit2='-Zscore';tmp_clim=[-0.8 0.8];
tmp_dFF =BytrialType.dFFzscore(:,:,:,Restrict_TrialTime_Bin);
 Tit2='-zscore-';tmp_clim=[-1 1];%tmp_clim=[-0.5 0.5];%
% case 3
% tmp_dFF =BytrialType.Pca; Tit2='-Pca';
% %tmp_dFF =zscore PCA
end

i_plot=i_plot+1;
tmp_dFFCorrect =tmp_dFF(i_trialtypelistCorrect,:,:,:);
tmp_dFFInCorrect =tmp_dFF(i_trialtypelistInCorrect,:,:,:);

if size(tmp_dFFCorrect,1)==1;
tmp_dFFCorrectAVG =squeeze((tmp_dFFCorrect));
else
tmp_dFFCorrectAVG =squeeze(nanmean(tmp_dFFCorrect));
end

if size(tmp_dFFInCorrect,1)==1;
tmp_dFFInCorrectAVG =squeeze((tmp_dFFInCorrect));
else
tmp_dFFInCorrectAVG =squeeze(nanmean(tmp_dFFInCorrect));
end

DiffCorrectInCorrect=tmp_dFFCorrectAVG - tmp_dFFInCorrectAVG;
% if opts_AVGBin ==1;
% Tit3='AVG every108ms';
% tmp_Val=[];
% tmp_Val(1,:,:,:)=DiffCorrectInCorrect;
% tmp_Val_AVG= Average_timeBin(tmp_Val,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe);
% BinCue=Bin0/(round(Average_Bin_Time/AllTrials_MultipleEpochs.tmp_time_byframe));
% tmp_Val=tmp_Val_AVG.Val;
% DiffCorrectInCorrect=squeeze(tmp_Val);
% else
% BinCue=Bin0;
% Tit3='allbin35ms';
% end

%VO change DiffCorrectInCorrect= permute(DiffCorrectInCorrect, [2,3,1]);

%Tit=[num2str(ByTrialType.List(i,:)),'n=',num2str(ByTrialType.nbroftrial(i))];
subplot(size(iCase,2),1,i_plot);
%plotMontageTrialTypeWithMap(DiffCorrectInCorrect, opts, Tit,1);
%Plot_MontageTrialType_WithMap(DiffCorrectInCorrect, opts.outline_map,opts.outline, [Tit,Tit2,Tit3],[],sm);Tit4=[];
Plot_MontageTrialType_WithMap(DiffCorrectInCorrect, opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit2,Tit4],[],sm);%Tit4=[];Tit1,
%Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit1,Tit3],[],sm);
%Plot_MontageTrialType_Nocrop(DiffCorrectInCorrect, [Tit,Tit2,Tit3],[],sm);Tit4='2hemi';
clim([tmp_clim(1) tmp_clim(2)]);
end
if save_plot==1;
Figure_names=[session_name,'Comparison_Plot_NewdFF2_',Tit0,Tit2,Tit4];%,Tit3
Save_the_figure2(Figure_names,Figure_File_names,1);
end
end
end
end
    
%% Comparison For Indivudual Condition (Correct/InCorrect)--
%Attention need to check on this one !!
save_plot=0;
%Average_Bin_Time=100;
sm=2;
for opts_AVGBin=0;%[0 1];%1;%
for ii_tmp=[1 2];%[1 2];%; 
    
    for iii_tmp=[1,2]        
      switch iii_tmp
        case 1
i_trialtypelist=ByTrialType.List((ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)==0 | ByTrialType.List(:,3)==0)),2:3);
Tit1='-1stim';
%tmp_saveName=
        case 2
i_trialtypelist=ByTrialType.List((ByTrialType.List(:,1)==0 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0)),2:3);
%tmp_saveName=
Tit1='-2stim';
      end 
    
figure;
i_plot=0;

for i_typetrial= 1:size(i_trialtypelist,1);
  
   i_trialtypelistCorrect=find(ismember(ByTrialType.List(:,1:3),[1 i_trialtypelist(i_typetrial,:)],'rows'));
   i_trialtypelistInCorrect=find(ismember(ByTrialType.List(:,1:3),[0 i_trialtypelist(i_typetrial,:)],'rows'));
   %Tit=num2str(i_trialtypelist(i_typetrial,:)); 
   Tit=['-Main(',num2str(ByTrialType.List(i_typetrial,2)),'-',num2str(ByTrialType.List(i_typetrial,3)),')-Dis(',num2str(ByTrialType.List(i_typetrial,4)),'-',num2str(ByTrialType.List(i_typetrial,5)),')'];

    
   switch ii_tmp;
case 1
tmp_dFF =BytrialType.dFF(:,:,:,Restrict_TrialTime_Bin);
Tit2='-DFF';tmp_clim=[-0.02 0.02];%tmp_clim=[-0.01 0.01];
tmp_clim=[-0.017 0.017];
 %Tit1='-dFF-';%
 case 2
% tmp_dFF =BytrialType.zscore; Tit2='-Zscore';tmp_clim=[-0.8 0.8];
tmp_dFF =BytrialType.dFFzscore(:,:,:,Restrict_TrialTime_Bin);
 Tit2='-zscore-';tmp_clim=[-0.5 0.5];%tmp_clim=[-1 1];
 tmp_clim=[-0.5 0.5];
% case 3
% tmp_dFF =BytrialType.Pca; Tit2='-Pca';
% %tmp_dFF =zscore PCA
end
    
 i_plot=i_plot+1;     
tmp_dFFCorrect =tmp_dFF(i_trialtypelistCorrect,:,:,:);
tmp_dFFInCorrect =tmp_dFF(i_trialtypelistInCorrect,:,:,:);

%tmp_dFFCorrectAVG =squeeze(nanmean(tmp_dFFCorrect));
%tmp_dFFInCorrectAVG =squeeze(nanmean(tmp_dFFInCorrect));
DiffCorrectInCorrect=tmp_dFFCorrect - tmp_dFFInCorrect;

% 
%  if opts_AVGBin ==1;
%          Tit3='AVG every108ms';
% tmp_Val=[];
% tmp_Val(1,:,:,:)=DiffCorrectInCorrect;         
% tmp_Val_AVG= Average_timeBin(tmp_Val,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe);
%      BinCue=Bin0/(round(Average_Bin_Time/AllTrials_MultipleEpochs.tmp_time_byframe));
% tmp_Val=tmp_Val_AVG.Val;   
% DiffCorrectInCorrect=squeeze(tmp_Val);
%    else 
%      BinCue=Bin0;
%      Tit3='allbin35ms';
%      DiffCorrectInCorrect=squeeze(DiffCorrectInCorrect);
%    end

%DiffCorrectInCorrect= permute(DiffCorrectInCorrect, [2,3,1]);    
    
%Tit=[num2str(ByTrialType.List(i,:)),'n=',num2str(ByTrialType.nbroftrial(i))];
subplot(size(i_trialtypelist,1),1,i_plot);
%plotMontageTrialTypeWithMap(DiffCorrectInCorrect, opts, Tit,1);
Tit5=['n=',num2str(ByTrialType.nbroftrial(i_trialtypelistCorrect)),'vs.',num2str(ByTrialType.nbroftrial(i_trialtypelistInCorrect))];
%Plot_MontageTrialType_WithMap(DiffCorrectInCorrect, opts.outline_map,opts.outline, [Tit,Tit1,Tit2,Tit3,Tit5],[],sm);Tit4=[];
%Plot_MontageTrialType_WithMap(DiffCorrectInCorrect, opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit2,Tit3],[],sm);Tit4=[];
Plot_MontageTrialType_WithMap(squeeze(DiffCorrectInCorrect), opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit1,Tit2,Tit5],[],sm);%Tit4=[];
%Plot_MontageTrialType_WithMap(DiffCorrectInCorrect, opts.outline_mapCrop,opts.outlineCrop, [Tit,Tit2,Tit3],[],sm);Tit4=[];
%Plot_MontageTrialType_Nocrop(DiffCorrectInCorrect, [Tit,Tit2,Tit3],[],sm);Tit4='2hemi';
%tmp_clim=[-0.02 0.02];
clim([tmp_clim(1) tmp_clim(2)]);
end

if save_plot==1; 
Figure_names=[session_name,'-Comparison_BytrialType_CorretInCorrect_NewdFF',Tit1,Tit2,Tit4];
Save_the_figure2(Figure_names,Figure_File_names,1);
end

     end
end
end

close all



 %%  Check up Timeline & position Figure 

% %Compute stim onset +/- 10 frame ; Compute RT +\- 10 frame
% %AllTrials_MultipleEpochs= LoadSelectedTrials_AllignonMultipleEpochs(opts,TrialsIndice,binAroundCue);
% binAroundCue=[4 10];Bin0=5;
% TimeToAllign=[[Beh.trial_data.records.trial_start_abs]',[[Beh.trial_data.records.trial_start_abs]'+[Beh.trial_data.records.reaction_time]'*1000],[[Beh.trial_data.records.trial_end_abs]'-500]];
% %TrialsIndice=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==32));
% TrialsIndice=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)==32 & ByTrialType.Vector(:,3)==0));
% AllTrials_MultipleEpochs= LoadSelectedTrials_AllignonMultipleEpochs(opts,TrialsIndice,binAroundCue,WFdatabytrial.trialtime,TimeToAllign,Bin0);
% TimeFo=[-150 -50];
% baseline_inds=find(AllTrials_MultipleEpochs.allBin_Time<TimeFo(2) & AllTrials_MultipleEpochs.allBin_Time>TimeFo(1))
% AllTRials_MultipleEpochs_dFF= calculateDFF_GiveBin(AllTrials_MultipleEpochs.Val, baseline_inds);
% %AVG_dFF=squeeze(nanmean(AllTRials_MultipleEpochs_dFF,1));
% %dFF_zscored = permute(dFF_zscored, [2,3,1]);

TimeToAllign=[[Beh.trial_data.records.trial_start_abs]',[[Beh.trial_data.records.trial_start_abs]'+[Beh.trial_data.records.reaction_time]'*1000],[[Beh.trial_data.records.trial_end_abs]'-500]];
TimeToAllign_Name={'CueOn','ReactioTime','Rew'};
TimeAroundCue=[200 300;200 300;200 300];
FrameRate=1/val.timeof1frameRestrict;
%%Bin0=??;
Restrict_Trialnumber=[1:size(TimeToAllign,1)]; 
%camLog_times;

[dFF_ResdtrictTime,FrametypeAllignCode,Frametime_AllignonfirstEvent] = RestrictToSelectedTrials_AllignonMultipleEpochs(dFF,camLog_times, TimeToAllign,TimeAroundCue,FrameRate,Restrict_Trialnumber);

%% To do and after delete below
% random trial variability
% Average Montage Allign on Event 1,2,3 then all with downsampling 
% Difference Rew Cueonset 
% Montage For all Correct to get an Overview and Video 
BytrialType.dFF=[];
for i=1:size(ByTrialType.List,1);
BytrialType.dFF(i,:,:,:)=nanmean(dFF_ResdtrictTime(:,:,:,ByTrialType.Occurence==i),4);
end

BytrialType.dFFzscore = Zscore3Dor4DdFFTrialType(BytrialType.dFF);
%% zscore the data
%  [tri,width, height, n_frames] = size(BytrialType.dFF);
%   %dFFforzscore = permute(BytrialType.dFF, [2,3,1,4]);
%   dFFforzscore = permute(BytrialType.dFF, [1,4,2,3]);
%   data2D = reshape(dFFforzscore,tri*n_frames, width,height);
%  %data2D = reshape( dFFforzscore, width*height, tri,n_frames);
%   data2D =permute( data2D , [2,3,1]);
%    data2D = reshape(data2D,tri*n_frames,width*height);
%    data2D =permute( data2D , [2,1]);
%    normalized = zscore(data2D);
%   zscored_dFF = reshape(normalized, width, height, tri*n_frames);
%   zscored_dFF =permute( zscored_dFF , [1,2,3]);
%   zscored_dFF = reshape(zscored_dFF,tri, n_frames,  width, height);
%   zscored_dFF =permute( zscored_dFF , [1,3,4,2]);
% 
%    
% 
%    BytrialType_dFF=BytrialType.dFF;
%    % Assuming that by trial data is trialxwidthxtime 
% 
%     [tria, width, height, n_frames] = size(BytrialType_dFF);
%     tmp_dFFforZ=[];
%     for i=1:tria;
%         tmp=squeeze(BytrialType_dFF(i,:,:,:));
%     [width, height, n_frames] = size(tmp);
%     data2D = reshape(tmp, width*height, n_frames);
%      tmp_dFFforZ=[tmp_dFFforZ,data2D];
%     end 
%     normalized = zscore(tmp_dFFforZ);
%     zscored_dFF = reshape(normalized, width, height, n_frames*tria);
%     zscored_dFF_bytrial =[];
%     for i=1:tria;
%         zscored_dFF_bytrial(i,:,:,:) = zscored_dFF(:,:,(n_frames*(i-1)+1):n_frames*i);
%     end 

%% Attrmtion to modif?integrate for now not sure usefull)
% Average_Bin_Time=100;dimoftime=4;
% if Average_Bin_Time>0;
% AllTRials_MultipleEpochs_dFF_RestrictBin= Average_timeBinNew(BytrialType.dFF,Frametime_AllignonfirstEvent,Average_Bin_Time,dimoftime);
% end 
save_plot=1;
sm=1;
%Restrict_Bin=[1:end];
for ii_tmp=2%[1 2];%[1,2]
for i_tmp=[1,2]

figure;
 switch i_tmp
        case 1
 i_trialtypelist=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)==0 | ByTrialType.List(:,3)==0));
 i_firstfig=0;
 Tit2='Correct-1stim';
        case 2
 i_trialtypelist=find(ByTrialType.List(:,1)==1 & (ByTrialType.List(:,2)>0 & ByTrialType.List(:,3)>0));
i_firstfig=0;%max(FrametypeAllignCode(:,1))+1;
 Tit2='Correct-2stim';
 end 

switch ii_tmp
        case 1
 tmp_dFF =squeeze(nanmean(BytrialType.dFF(i_trialtypelist,:,:,:),1));%Attention no restriction in normal mode!!!
 Tit1='-dFF-';%tmp_clim=[-0.02 0.02];
 tmp_clim=[0 0.1];
        case 2
 tmp_dFF =squeeze(nanmean(BytrialType.dFFzscore(i_trialtypelist,:,:,:),1));%A%Attention no restriction in normal mode!!!
 Tit1='-dFFzscore-';%tmp_clim=[-0.02 0.02];
 tmp_clim=[-1 1];
end 

    
 for ii=1:max(FrametypeAllignCode(:,1))
%subplot((max(FrametypeAllignCode(:,1))+1)*2,1,ii+i_firstfig);
subplot((max(FrametypeAllignCode(:,1))+1),1,ii+i_firstfig);
Tit=[Tit1,Tit2,TimeToAllign_Name{ii},'Bin0=',num2str(BinZeros)];%,'n=',num2str(ByTrialType.nbroftrial(i))
BinZeros=find(FrametypeAllignCode(FrametypeAllignCode(:,1)==ii,2)==1);
Plot_MontageTrialType_WithMap(tmp_dFF(:,:,FrametypeAllignCode(:,1)==ii), opts.outline_mapCrop,opts.outlineCrop,Tit,[],sm);
clim([tmp_clim(1) tmp_clim(2)]);
 end
%subplot((max(FrametypeAllignCode(:,1))+1)*2,1,max(FrametypeAllignCode(:,1))+1+i_firstfig);
subplot((max(FrametypeAllignCode(:,1))+1),1,max(FrametypeAllignCode(:,1))+1+i_firstfig);
%AfterChoice=tmp_dFF(:,:,FrametypeAllignCode(:,1)==2); AfterCue=tmp_dFF(:,:,FrametypeAllignCode(:,1)==1);
AfterRew=tmp_dFF(:,:,FrametypeAllignCode(:,1)==3); AfterCue=tmp_dFF(:,:,FrametypeAllignCode(:,1)==1);
%Plot_MontageTrialType_WithMap(AfterChoice(:,:,13:16)-AfterCue(:,:,13:16), opts.outline_mapCrop,opts.outlineCrop,'CompareChoice-Cue',[],sm);clim([1 2]);
AfterRew=tmp_dFF(:,:,FrametypeAllignCode(:,1)==3); AfterCue=tmp_dFF(:,:,FrametypeAllignCode(:,1)==1);
%subplot(size(i_trialtypelist,1),1,i_plot);
Plot_MontageTrialType_WithMap(AfterRew(:,:,1:4)-AfterCue(:,:,13:16), opts.outline_mapCrop,opts.outlineCrop,'CompareRew-Cue',[],sm);%clim([1 2]);

%plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit,1);

end
end 

if save_plot==1; 
%Figure_names=[opts.session(1:13),'Timeline_ByTrialType_NewdFF',Tit1,Tit3,Tit2];
Figure_names=[session_name,'Timeline_Multievent_NewdFFT',Tit1,Tit2];
Save_the_figure2(Figure_names,Figure_File_names,1);
end
end
end
%Index = find(contains(TypeTrialMatrix.name,'NonRew-All'))
end
close all;



% %
% save_plot=1;
% Average_Bin_Time=100;
% sm=1;
% for icase=[1:2];    
% for  opts_AVGBin =[0:1];  
%     
%     figure; 
%     switch icase
%         case 1
%   if opts_AVGBin==1;
% AllTRials_MultipleEpochs_dFF_RestrictBin= Average_timeBin(AllTRials_MultipleEpochs_dFF,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe);
% end 
% %figure;
% tmp_Val=AllTRials_MultipleEpochs_dFF;
% if opts_AVGBin==1;
% tmp_Val=AllTRials_MultipleEpochs_dFF_RestrictBin.Val;
% end 
% tmp_dFF=squeeze(nanmean(tmp_Val,1));
% Tit1='dFFAllignonCue-RT400-Rew'
% tmp_clim=[-0.005 0.03];
%         case 2 % Zscore  
% AVG_dFF=nanmean(AllTRials_MultipleEpochs_dFF,1);
% [dFF_zscored, dFF_pca] = calculateDFF_ZscorePCA(AVG_dFF,'z-score',true);
% dFF_zscoredR(1,:,:,:)=permute(dFF_zscored,[3 1 2]);
% if opts_AVGBin==1;
% AllTRials_MultipleEpochs_dFF_RestrictBin_Zscore= Average_timeBin(dFF_zscoredR,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe)
% end
% tmp_Val=dFF_zscoredR;
% if opts_AVGBin==1;
% tmp_Val=AllTRials_MultipleEpochs_dFF_RestrictBin_Zscore.Val;
% end
% %rawtmp_dFF=squeeze(nanmean(AllTRials_MultipleEpochs_dFF_RestrictBin.Val,1));
% tmp_dFF =squeeze(tmp_Val);
% Tit1='dFF_ZscoreAllignOnCue-RT400-Rew';
% tmp_clim=[-2 2];
%     end 
%  if opts_AVGBin ==1;Tit2='avgbin100ms-bin2-3'
%  else Tit2='allbin-bin5-10';
%  end
%  
% %%plot Figure
% subplot(2,1,1)
% tmp_dFF = permute(tmp_dFF, [2,3,1]);
% %rawtmp_dFF = permute(tmp_dFF, [2,3,1]);
% %plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit,1);
% Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_map,opts.outline, [Tit1,Tit2],[],1)
% clim([tmp_clim(1) tmp_clim(2)]);
% 
% subplot(2,1,2)
% if opts_AVGBin==1;
% tmp_dFFComp=tmp_dFF(:,:,14:15)-tmp_dFF(:,:,4:5);
% Plot_MontageTrialType_WithMap(tmp_dFFComp, opts.outline_map,opts.outline, [Tit1,Tit2,'CompBeforeOpenAfterRew'],[],sm)
% else
% tmp_dFFComp=tmp_dFF(:,:,40:45)-tmp_dFF(:,:,10:15);
% Plot_MontageTrialType_WithMap(tmp_dFFComp, opts.outline_map,opts.outline, Tit,[Tit1,Tit2,'CompBeforeOpenAfterRew'],sm)
% end
% 
% 
% if save_plot==1;
% File_names='J:\data\user\virginie\analysis\Figure\Widefield\'; 
% Figure_names=[opts.session(1:13),'Timeline_Multiple_AllignANDCompar-Rew-Cue2',Tit1,Tit2];
% Save_the_figure2(Figure_names,File_names,1);
% end
% 
% end
% end
% 
% close all;
% %% Example Random trials & Average Video and Image
% 
% binAroundCue=[5 16];Bin0=6;
% TimeToAllign=[Beh.trial_data.records.trial_start_abs]';
% %TrialsIndice=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0 & ByTrialType.Vector(:,3)==32));
% TrialsIndice=find(ByTrialType.Vector(:,1)==1 & (ByTrialType.Vector(:,2)>0));%Took only correct trial with anystim on ComtraSide 
% AllTrials_MultipleEpochs= LoadSelectedTrials_AllignonMultipleEpochs(opts,TrialsIndice,binAroundCue,WFdatabytrial.trialtime,TimeToAllign,Bin0);
% TimeFo=[-150 -50];
% baseline_inds=find(AllTrials_MultipleEpochs.allBin_Time<TimeFo(2) & AllTrials_MultipleEpochs.allBin_Time>TimeFo(1))
% [AllTRials_MultipleEpochs_dFF, FoForallTrials]= calculateDFF_GiveBin(AllTrials_MultipleEpochs.Val, baseline_inds);
% 
% Selected_AllTRials_MultipleEpochs_raw(2:6,:,:,:)=AllTrials_MultipleEpochs.Val(2:6,:,:,:);
% Selected_AllTRials_MultipleEpochs_raw(1,:,:,:)=nanmean(AllTrials_MultipleEpochs.Val,1);
% Selected_AllTRials_MultipleEpochs_dFF(2:6,:,:,:)=AllTRials_MultipleEpochs_dFF(2:6,:,:,:);
% Selected_AllTRials_MultipleEpochs_dFF(1,:,:,:)=nanmean(AllTRials_MultipleEpochs_dFF,1);
% % So here FIRST ONE is average and all other are exemple !!!
% 
% for i=1:size(Selected_AllTRials_MultipleEpochs_dFF,1);
% [dFF_zscored, dFF_pca] = calculateDFF_ZscorePCA(Selected_AllTRials_MultipleEpochs_dFF(i,:,:,:),'z-score',true);
% Selected_AllTRials_MultipleEpochs_zscore(i,:,:,:)=permute(dFF_zscored,[3,1,2]);
% Selected_AllTRials_MultipleEpochs_Pca(i,:,:,:)=permute(dFF_pca,[3,1,2]);
% %BytrialType.FoList{i}=
% end

%Average_Bin_Time=100;
%%
% save_plot=1;
% Average_Bin_Time=100;
% sm=1;
% for icase=[1,2,4];      
% for  opts_AVGBin =[0:1];  
%     
%     figure;    
%     for i_trial=1:size(Selected_AllTRials_MultipleEpochs_dFF,1);
%     subplot(size(Selected_AllTRials_MultipleEpochs_dFF,1),1,i_trial);   
%     
%     switch icase
%         case 1
% tmp_Val=Selected_AllTRials_MultipleEpochs_dFF(i_trial,:,:,:);
% tmp_clim=[-0.005 0.01];
% Tit1=['dFF-Allign on Cue-itrial-',num2str(ByTrialType.Vector(TrialsIndice(i_trial),:))];
% Tit0=['dFF'];
%         case 2 % Zscore  
% tmp_Val=Selected_AllTRials_MultipleEpochs_zscore(i_trial,:,:,:);
% Tit1=['dFF-Zscore Allign on Cue-itrial-',num2str(ByTrialType.Vector(TrialsIndice(i_trial),:))];
% Tit0=['dFF-Zscore'];
% tmp_clim=[-2 2];
%         case 3
% 
% tmp_Val=Selected_AllTRials_MultipleEpochs_raw(i_trial,:,:,:);
% Tit1=['Raw-Allign on Cue-itrial-',num2str(ByTrialType.Vector(TrialsIndice(i_trial),:))];
% Tit0=['Raw'];
% tmp_clim=[2700 3000];
%       
%          case 4
% 
% tmp_Val=Selected_AllTRials_MultipleEpochs_Pca(i_trial,:,:,:);
% Tit1=['dFF-ZscorePCA Allign on Cue-itrial-',num2str(ByTrialType.Vector(TrialsIndice(i_trial),:))];
% Tit0=['dFF-ZscorePCA'];
% tmp_clim=[-2 2];
%     end
%     
% 
% 
%  if opts_AVGBin ==1;Tit2='avgbin108ms'
% tmp_Val_AVG= Average_timeBin(tmp_Val,AllTrials_MultipleEpochs.allBin_Time,Average_Bin_Time,AllTrials_MultipleEpochs.tmp_time_byframe);
%      BinCue=Bin0/(round(Average_Bin_Time/AllTrials_MultipleEpochs.tmp_time_byframe));
% tmp_Val=tmp_Val_AVG.Val;   
%  else 
%      BinCue=Bin0;
%  Tit2='allbin35ms';
%  end
%  
% tmp_dFF =squeeze(tmp_Val);
% %%plot Figure
% %subplot(2,1,1)
% tmp_dFF = permute(tmp_dFF, [2,3,1]);
% %rawtmp_dFF = permute(tmp_dFF, [2,3,1]);
% %plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit,1);
% Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_map,opts.outline, [Tit1,Tit2],[],sm)
% clim([tmp_clim(1) tmp_clim(2)])
%     end 
% 
% 
% if save_plot==1;
% File_names='J:\data\user\virginie\analysis\Figure\Widefield\'; 
% Figure_names=[opts.session(1:13),'Timeline_AverageTrialANDRsndomExample',Tit0,Tit2];
% Save_the_figure2(Figure_names,File_names,1);
% end
% 
% end 
% end
% 
% % TO DO : Show Video
% %% Save Part
% File_names='J:\data\user\virginie\analysis\Figure\Widefield\'; 
% Figure_names=[opts.session(1:13),'dFFMultipeEpochsAllignAVG']
% Figure_names=[opts.session(1:13),'dFF_Zscore_MultipeEpochsAllign_allBin']
% Figure_names=[opts.session(1:13),'dFF_MultipeEpochsAllign_allBin']
% Figure_names=[opts.session(1:13),'dFFZscore_MultipeEpochsAllign_AVG']
% 
% %opts.session(1:13)
% Save_the_figure2(Figure_names,File_names,3);
% 
% %%             
% figure;
% tmp_dFF=squeeze(nanmean(AllTRials_MultipleEpochs_dFF_RestrictBin.Val,1));
% tmp_dFF = permute(tmp_dFF, [2,3,1]);
% %plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit,1);
% Plot_MontageTrialType_WithMap(tmp_dFF, opts.outline_map,opts.outline, Tit,[],1)
% figure;
% tmp_dFFComp=tmp_dFF(:,:,14:15)-tmp_dFF(:,:,4:5);
% Plot_MontageTrialType_WithMap(tmp_dFFComp, opts.outline_map,opts.outline, Tit,[],1)
% 
% Tit=['test'];
% figure 
% tmp_dFF=squeeze(nanmean(AllTRials_MultipleEpochs_dFF,1));
% tmp_dFF = permute(tmp_dFF, [2,3,1]);
% tmp_dFF1=squeeze(AllTRials_MultipleEpochs_dFF(1,:,:,:));
% tmp_dFF1= permute(tmp_dFF1, [2,3,1]);
% 
% tmp_dFFComp=tmp_dFF(:,:,20:30)-tmp_dFF(:,:,40:50);
% figure;
% %tmp_dFFComp(:,:,1)=Smooth(tmp_dFFComp(:,:,1),2);
% %tmp_dFFComp(:,:,2)=Smooth(tmp_dFFComp(:,:,2),2);
% %tmp_dFFComp(:,:,3)=Smooth(tmp_dFFComp(:,:,3),2);
% %tmp_dFFComp(:,:,4)=Smooth(tmp_dFFComp(:,:,4),2);
% %tmp_dFFComp(:,:,5)=Smooth(tmp_dFFComp(:,:,5),2);
% %tmp_dFFComp(:,:,6)=Smooth(tmp_dFFComp(:,:,6),2);
% %for i=1:size()
% %tmp_dFFComp=smooth3(tmp_dFFComp,2);
% plotMontageTrialTypeWithMap(tmp_dFFComp, opts, Tit,1);
% %tmp_dFF = permute(tmp_dFF, [2,3,1]);
% % AVG=squeeze(nanmean(tmp_Raw,1));
% %tmp_Raw_AVG = bsxfun(@rdivide,tmp_Raw ,AVG);
% figure;
% plotMontageTrialTypeWithMap(tmp_dFF, opts, Tit);
% plotMontageTrialTypeWithMap(tmp_dFF1, opts, Tit);
% figure;
% plotMontageTrialTypeWithMap(tmp_dFF(:,:,1:5:end), opts, Tit);
% plotMontageTrialTypeWithMap(tmp_dFF1(:,:,1:5:end), opts, Tit);
% 
% 
% size(AllTrials_MultipleEpochs)
% %[~,tmp]=min(abs(Ind_Trials_Epochs.trialtime{iCondition}-Ind_Trials_Epochs.SMcueonset_time(iCondition)));
% % modif_trial_db=Make_trial_db_moreusable(trial_db.records,1,1,5);





%%

            %% Loop over trials and collect stim information and frame bin number  
            
            try
                N=size(Ind_Trials_Epochs.quietstate_corrected,1);
                self.stim_matrix=zeros(N,7);
                for iCondition=1:N
                     epoch_times=Ind_Trials_Epochs.quietstate_corrected(iCondition,:);
     
                    stim_sel=core.between(stim_times_corrected,epoch_times);
                    stim_data=Vstim(stim_sel,:);
                    stim_data(isnan(stim_data(:,5)),:)=[];
                    
                        loop_nr=0; % no loops within epochs allowed
                        stim_props=[unique(stim_data(:,5:6),'rows')];
                        %stim_props=stim_props(stim_props(:,2)==1,:);
                        stim_props=[stim_props loop_nr];
                        
                        cam_sel=core.between(camLog_times,epoch_times);
                        cam_data=find(cam_sel);
                        frame_times=cam_data([1 end])';
                        
                        %%
                        self.stim_matrix(iCondition,:)=[iCondition stim_props frame_times diff(frame_times)+1];   
                end
            catch
                lasterr
                keyboard
            end
                        
            %% Use the memory map trick to get all frames recorded a the same bar position            
            % make sure we have a matchin cam frame for each recorded pulse, interpolate the gaps if needed
            tif_offset=368; % same as for face data! 
            tif_offset=1;
            if exist(Tif_folder,'dir')                
                memmap=core.classes.tif_sequence(Tif_folder,tif_offset);
            end            
               % if 0
                %%examine data to check offset
                %im=memmap.get_frames(1);
                %im=power(double(im),.5);
                %imshow(im,[])
                %end

            %% Exctract trial frame base on mmap and save them as individual mat file
           if optionsavetrial==1
            if ~exist([val.folderdpcomputer,'\analysis\',val.SessName,'\',val.outputFolderName],'dir')
                mkdir([val.folderdpcomputer,'\analysis\',val.SessName],val.outputFolderName)
            end
           end 
            movie_data_toPlot=NaN(memmap.nCols,memmap.nRows,18,N); %movie_data_toPlot=NaN(memmap.nCols,memmap.nRows,56,N); 
            for iCondition=1:N 
                %iCondition
                 %try
                  condition_data=self.stim_matrix(iCondition,:); 
                  if condition_data(6)>memmap.nFrames;
                     warning(sprintf('%d trial: stop frame saving ',iCondition));
                  break;
                  end 
                 mov=memmap.get_frames(condition_data(5):condition_data(6));    
                 Ind_Trials_Epochs.name{iCondition}= ['trial',num2str(iCondition),'.mat'];
                 mov=squeeze(mov);
                 
                    if optionsavetrial==1
                 save([val.folderdpcomputer,'\analysis\',val.SessName,'\',val.outputFolderName,'\',Ind_Trials_Epochs.name{iCondition}],'mov')
                    end 
                    
                 Ind_Trials_Epochs.trialtime{iCondition}= camLog_times(condition_data(5):condition_data(6));
                 [~,tmp]=min(abs(Ind_Trials_Epochs.trialtime{iCondition}-Ind_Trials_Epochs.SMcueonset_time(iCondition)));
                 Ind_Trials_Epochs.CueOnsetbin(iCondition)=tmp;
                 
                 % just for further figure/video
                   %if iCondition>1;
                       %try; movie_data_toPlot(:,:,:,iCondition)=mov(:,:,[(tmp-5):(tmp+50)]); catch;end %%%%%%%%Really need to correct this !!
                 if iCondition>1;movie_data_toPlot(:,:,:,iCondition)=mov(:,:,[(tmp-2):(tmp+15)]);
                  %iCondition
                 end  
                 
                 %catch
                 
                 %end
             end
            Ind_Trials_Epochs.mmapbin=self.stim_matrix(:,5:6);
            Ind_Trials_Epochs.stim_props=self.stim_matrix(:,2:3);
            Ind_Trials_Epochs.IDandprop=val;
            
             if optionsavetrial==1
            save([val.folderdpcomputer,'\analysis\',val.SessName,'\',val.outputFolderName,'\','TrialbyTrialID.mat'],'Ind_Trials_Epochs')
             end  

             %% Back to MG code

    %% Extract ROIs
    if isfield(opts, 'registered')
        opts.N_TRIALS = sum(~cellfun(@isempty, opts.stack_idx));
        opts = getPreStim(opts);
        opts = getStimDuration(opts);
        opts = getActiveTrials(opts, 20); % window_size = 20
        outline_map = round(diff(opts.registered),1);
        outline_map2 = outline_map;
        inds = find(outline_map);
        inds_zero = find(outline_map == 0);
        outline_map2(inds) = 0;
        outline_map2(inds_zero) = 1;
        outline_map2(512,512) = 1;
        opts.outline_map = outline_map2;
        opts.fps = double(opts.fps);
        baseline_range = [-1.8 -0.8];
    
        start_time = tic;
        ROI_mat = getROIMatFromStack(stack, opts); % trials by regions by time
        end_time = toc(start_time);
        fprintf('ROI mat computation took %f minutes \n', end_time/60)
        save(fullfile(analysis_folder, session_name, 'ROI_mat_globalDFF_bothHS.mat'), 'ROI_mat');
    end

  

     %% dFF montage
%     if isfield(opts, 'registered')
%         montage_start = tic;
%         opts.N_TRIALS = sum(~cellfun(@isempty, opts.stack_idx));
%         opts = getPreStim(opts);
%         opts = getStimDuration(opts);
%         opts = getActiveTrials(opts, 20); % window_size = 20
%         outline_map = round(diff(opts.registered),1);
%         outline_map2 = outline_map;
%         inds = find(outline_map);
%         inds_zero = find(outline_map == 0);
%         outline_map2(inds) = 0;
%         outline_map2(inds_zero) = 1;
%         outline_map2(512,512) = 1;
%         opts.outline_map = outline_map2;
%         opts.fps = double(opts.fps);
%         if opts.fps == 0
%             opts.fps = double(25);
%         end
%         opts.stimStartFrame = round(opts.preStim*opts.fps);
%         opts.analysis_folder = analysis_folder;
%         opts.session = session_name;
%         baseline_range = [-1.8 -0.8];
%         outline_map = imcrop(opts.outline_map, rectout);
%         % plot bar plot
%         visual = getAverageConditionStack(stack, opts, baseline_range, 'visual', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
%         tactile = getAverageConditionStack(stack, opts, baseline_range, 'somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
%         vistact = getAverageConditionStack(stack, opts, baseline_range, 'visual_and_somatosensory', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
%         none = getAverageConditionStack(stack, opts, baseline_range, 'none', 'stim_period_no_licks', 0.5, 'timeBeforeStimOnset', 0.1);
%         timepoints = [-0.2, -0.1, 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6];
%         
%         montage_visual = zeros(size(visual, 2), size(visual, 1), length(timepoints)-1);
%         montage_tactile = zeros(size(tactile, 2), size(tactile, 1), length(timepoints)-1);
%         montage_none = zeros(size(none, 2), size(none, 1), length(timepoints)-1);
%         montage_vistact = zeros(size(vistact, 2), size(vistact, 1), length(timepoints)-1);
%         
%         for i = 1:length(timepoints)-1
%             montage_visual(:,:, i) = rot90(squeeze(mean(visual(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
%             montage_tactile(:,:, i) = rot90(squeeze(mean(tactile(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
%             montage_vistact(:,:, i) = rot90(squeeze(mean(vistact(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
%             montage_none(:,:, i) = rot90(squeeze(mean(none(:,:, (opts.stimStartFrame+round(timepoints(i)*opts.fps):(opts.stimStartFrame+round(timepoints(i+1)*opts.fps)))), 3, 'omitnan')).*outline_map.*BW, -1);
%         end
%         
%         fig = figure('Name', 'dF/F Montage');
%         titles_montage = {'-150ms', '-50ms', '50ms', '150ms', '250ms', '350ms', '450ms', '550ms'};
%         tt = tiledlayout(4, 1, 'TileSpacing', 'tight');
%         fig.WindowState = 'maximized';
%         cmap = colormap_BlueWhiteRed();
%         color_limit = [-0.01, 0.01]; % explore the effect of this on the plot
%         constant = length(timepoints)-1;
%         for i = 1:4
%     %         subaxis(4,constant,i, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
%             subplot(4,1,1)
%             montage(montage_visual, 'Size', [1, size(montage_visual, 3)]);
%             colormap(cmap);
%             daspect([1 1 1])
%             set(gca, 'clim', color_limit);
%             axis off
%             title('Visual stimulus', 'FontSize',16);
%         
%     %         subaxis(4,constant,i+constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
%             subplot(4,1,2)
%             montage(montage_tactile, 'Size', [1, size(montage_tactile, 3)]);
%     %         imagesc(rot90(squeeze(montage_tactile(:,:,i)).*outline_map.*BW, -1));
%             colormap(cmap);
%             daspect([1 1 1])
%             set(gca, 'clim', color_limit);
%             axis off
%             title('Tactile stimulus', 'FontSize',16);
%         
%     %         subaxis(4,constant,i+2*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
%     %         imagesc(rot90(squeeze(montage_vistact(:,:,i)).*outline_map.*BW, -1));
%             subplot(4,1,3)
%             montage(montage_vistact, 'Size', [1, size(montage_vistact, 3)]);
%             colormap(cmap);
%             daspect([1 1 1])
%             set(gca, 'clim', color_limit);
%             axis off
%             title('Visual + Tactile Stimulus', 'FontSize',16);
%         
%     %         subaxis(4,constant,i+3*constant, 'SpacingHorizontal',0, 'SpacingVertical', 0.05);
%     %         imagesc(rot90(squeeze(montage_none(:,:,i)).*outline_map.*BW, -1));
%             subplot(4,1,4)
%             montage(montage_none, 'Size', [1,size(montage_none, 3)]);
%             colormap(cmap);
%             daspect([1 1 1])
%             set(gca, 'clim', color_limit);
%             axis off
%             title('None stimulus (gray screen)', 'FontSize',16);
%         end
%         h = axes(fig,'visible','off'); 
%         c = colorbar(h,'Position',[0.93 0.168 0.022 0.7]);  % attach colorbar to h
%         colormap(c,cmap)
%         caxis(h, color_limit); 
%         savefigtitle = fullfile(opts.analysis_folder, opts.session, 'montage_stack_noLicks_02s-0.6s_0.5_downsampledF0_2pF0');
%         savefig([savefigtitle '.fig'])
%         saveas(gcf, [savefigtitle '.png'])
%     else
%         disp('This operation cannot be performed because atlas alignment data is missing');
%     end
    
   

    %% NMF
    fprintf('Std computation for normalization')
    [~, std_data] = getMeanSTDStack(stack);
    % std_data = computeMovingSTDStack(stack, 1500);
    start_time = tic;
    stack = normalizeStack(stack, std_data);
    end_time = toc(start_time);
    fprintf('Normalization (unit variance) took %f minutes \n', end_time/60);
    opts.analysis_folder = analysis_folder;
    opts.session = session_name;
    tic
    if exist('BW', 'var')
        BW = double(BW);
        BW(BW==0) = NaN;
        BW_flat = reshape(BW, [size(stack.Data.frames, 1)*size(stack.Data.frames, 2), 1]);
        Options = statset('UseParallel', 0);
        n_components = 20;
        ind_inf = ~isfinite(stack.Data.frames);
        stack.Data.frames(ind_inf) = 0;
        stack.Data.frames(stack.Data.frames<0)=0;
        stack_reshaped = reshape(stack.Data.frames, [shapes(1)*shapes(2) shapes(3)]);
    
        twoPerct = prctile(stack_reshaped, 2, 'all');
        if twoPerct < 0
            stack_reshaped = stack_reshaped - twoPerct;
        end
        stack_reshaped(stack_reshaped < 0) = 0;
        stack_reshaped(isnan(BW_flat),:)=0;
        stack_reshaped(isnan(stack_reshaped)) = 0;
        stack_reshaped(isinf(stack_reshaped)) = 0;
        [W, H, D] = nnmf(stack_reshaped, n_components, 'options', Options);
        nmf_time = toc;
        fprintf('NMF on full video took %.2f minutes. \n', nmf_time/60)
    
        fig = figure('Name', 'NMF Components top 10');
        tile = tiledlayout('flow');
        tile.Padding = "compact";
        tile.TileSpacing = "tight";
        fig.WindowState = 'maximized';
        Wc=reshape(W,shapes(1),shapes(2),n_components);
        for cc = 1:n_components
            nexttile
            img_data = squeeze(Wc(:,:,cc))';
            h = imagesc(img_data);
            set(h, 'AlphaData', ~isnan(img_data))
            % clim([0,0.5])
            colormap(brewermap(128, '*Spectral'))
            daspect([1,1,1])
            colorbar
            xticks([])
            yticks([])
            title(sprintf('C:%d', cc))
        end
        sgtitle(sprintf('%s - NNMF: %d components', session_name, n_components), 'interpreter', 'none')
        savefigtitle = fullfile(opts.analysis_folder, opts.session, 'nmf_components');
        savefig([savefigtitle '.fig'])
        saveas(gcf, [savefigtitle '.png'])
    end
    
    savematname = fullfile(opts.analysis_folder, opts.session, 'NNMF_components.mat');
    save(savematname, 'W', 'H', 'D', 'n_components', '-v7.3');
    
    % create ROI trial matrix and save in corresponding analysis folder
    
    
    clear all
    close all
    delete('*.dat')
end