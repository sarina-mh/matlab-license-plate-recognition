clc;clear;close all;clearvars;  

dirInfo=dir('./p2/Map Set/');
fileNames={dirInfo.name};
imageNames=fileNames(3:end);


TRAIN2=cell(2,numel(imageNames));
TRAIN2(1,:)=cellfun(@(f) imresize(imread(['./p2/Map Set','\',f]),[100,80]),imageNames,'UniformOutput',false);
TRAIN2(2,:)=cellfun(@(f) f(1:1+(numel(f)~=5)),imageNames,'UniformOutput',false);

save('TRAININGSET2.mat','TRAIN2');
clear;
