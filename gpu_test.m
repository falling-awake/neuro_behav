A = magic(5000);
f = ones(1,20)/20;
tic;
B = filter(f, 1, A);
tCPU = toc;
disp(['Total time on CPU:       ' num2str(tCPU)])
%% Filter a matrix on GPU
tic;
AonGPU = gpuArray(A);
BonGPU = filter(f, 1, AonGPU);
BonCPU = gather(BonGPU);
wait(gpuDevice)
tGpu = toc;
disp(['Total time on GPU:       ' num2str(tGpu)])
%% Look at computation time only
tic;
BonGPU = filter(f, 1, AonGPU);
wait(gpuDevice)
tCompGpu = toc;
disp(['Computation time on GPU: ' num2str(tCompGpu)])
%%
y = gpuArray(rand(100000, 1));
X = gpuArray([ones(100000, 1), rand(100000, 1)]);
[b, bint, ~, ~, stats] = regress(y, X);
