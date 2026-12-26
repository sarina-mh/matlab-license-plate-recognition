clear;
clc;
close all;

% 1
[selectedVideo, selectedFolder] = uigetfile( ...
    {'*.mp4;*.avi;*.mov', 'Video Files (*.mp4, *.avi, *.mov)'}, ...
    'Select a traffic video');


videoFullPath = fullfile(selectedFolder, selectedVideo);
videoSource = VideoReader(videoFullPath);

% 2
scriptFolder = fileparts(mfilename('fullpath'));

plateTemplatePath = fullfile(scriptFolder, 'blue_template_2.png');
charDatabasePath = fullfile(scriptFolder, 'TRAININGSET2.mat');
plateTemplate = imread(plateTemplatePath);
loadedDatabase = load(charDatabasePath, 'TRAIN2');
charDatabase = loadedDatabase.TRAIN2;
if size(plateTemplate, 3) == 3
    plateTemplateGray = rgb2gray(plateTemplate);
else
    plateTemplateGray = plateTemplate;
end

motionDetector = vision.ForegroundDetector( ...
    'NumGaussians', 3, ...
    'NumTrainingFrames', 40, ...
    'MinimumBackgroundRatio', 0.7);

minCarArea = 700;
maxCentroidShift = 80;
maxMissingFrames = 8;
plateEvery = 10;

resizeWidth = 800;

vehicleTracks = struct( ...
    'id', {}, ...
    'centroid', {}, ...
    'bbox', {}, ...
    'speed', {}, ...
    'plate', {}, ...
    'missed', {});

nextTrackId = 1;
frameCount = 0;
fps = videoSource.FrameRate;

% Save annotated video
[~, sourceName, ~] = fileparts(selectedVideo);
resultPath = fullfile(selectedFolder, [sourceName, '_tracked.mp4']);

resultWriter = VideoWriter(resultPath, 'MPEG-4');
resultWriter.FrameRate = fps;
open(resultWriter);

frameLimit = min(round(videoSource.Duration * fps), ...
                round(60 * fps));

figure('Name', 'Processing traffic video', ...
       'NumberTitle', 'off');


while hasFrame(videoSource) && frameCount < frameLimit

    frameCount = frameCount + 1;
    currentFrame = readFrame(videoSource);

    % Resize while preserving aspect ratio
    resizeFactor = resizeWidth / size(currentFrame, 2);
    currentFrame = imresize(currentFrame, resizeFactor);

    frameH = size(currentFrame, 1);
    frameW = size(currentFrame, 2);

    % Detect moving foreground objects
    motionMask = motionDetector(currentFrame);

    % Remove noise and fill holes
    motionMask = imopen( ...
        motionMask, strel('rectangle', [3 3]));

    motionMask = imclose( ...
        motionMask, strel('rectangle', [9 9]));

    motionMask = imfill(motionMask, 'holes');
    motionMask = bwareaopen(motionMask, minCarArea);
    blobComponents = bwconncomp(motionMask);
    blobProps = regionprops(blobComponents, ...
        'Area', 'BoundingBox', 'Centroid');
    blobBoxes = reshape(vertcat(blobProps.BoundingBox), [], 4);
    blobCentroids = reshape(vertcat(blobProps.Centroid), [], 2);
    blobAreas = reshape([blobProps.Area], [], 1);

    isVehicle = blobAreas >= minCarArea & ...
        blobBoxes(:,3) >= 25 & blobBoxes(:,4) >= 20 & ...
        blobBoxes(:,3) <= 0.85 * frameW & ...
        blobBoxes(:,4) <= 0.90 * frameH;

    detections = struct( ...
        'bbox', num2cell(blobBoxes(isVehicle,:), 2), ...
        'centroid', num2cell(blobCentroids(isVehicle,:), 2));

    if ~isempty(vehicleTracks)
        missedCounts = num2cell([vehicleTracks.missed] + 1);
        [vehicleTracks.missed] = missedCounts{:};
    end

    trackUsed = false(1, numel(vehicleTracks));
    detectionUsed = false(1, numel(detections));

    if ~isempty(vehicleTracks) && ~isempty(detections)

        trackPoints = vertcat(vehicleTracks.centroid);
        detectionPoints = vertcat(detections.centroid);

        distMatrix = hypot( ...
            trackPoints(:,1) - detectionPoints(:,1)', ...
            trackPoints(:,2) - detectionPoints(:,2)');
        while true

            [smallestDist, linearIdx] = min(distMatrix(:));

            if isinf(smallestDist) || ...
                    smallestDist > maxCentroidShift
                break;
            end

            [trackIdx, detIdx] = ind2sub(size(distMatrix), linearIdx);

            if trackUsed(trackIdx) || detectionUsed(detIdx)
                distMatrix(trackIdx,detIdx) = Inf;
                continue;
            end

            previousCentroid = vehicleTracks(trackIdx).centroid;
            latestCentroid = detections(detIdx).centroid;
            frameDt = 1 / fps;

            vehicleTracks(trackIdx).speed = ...
                norm(latestCentroid - previousCentroid) / frameDt;

            vehicleTracks(trackIdx).centroid = latestCentroid;
            vehicleTracks(trackIdx).bbox = detections(detIdx).bbox;
            vehicleTracks(trackIdx).missed = 0;

            trackUsed(trackIdx) = true;
            detectionUsed(detIdx) = true;

            distMatrix(trackIdx,:) = Inf;
            distMatrix(:,detIdx) = Inf;
        end
    end

    unmatchedIdx = find(~detectionUsed);

    if ~isempty(unmatchedIdx)

        freshTracks = struct( ...
            'id', num2cell(nextTrackId + (0:numel(unmatchedIdx)-1)), ...
            'centroid', {detections(unmatchedIdx).centroid}, ...
            'bbox', {detections(unmatchedIdx).bbox}, ...
            'speed', 0, ...
            'plate', 'Detecting...', ...
            'missed', 0);

        vehicleTracks = [vehicleTracks, freshTracks];
        nextTrackId = nextTrackId + numel(unmatchedIdx);
    end
    if ~isempty(vehicleTracks)
        vehicleTracks = vehicleTracks([vehicleTracks.missed] <= maxMissingFrames);
    end

    annotatedFrame = currentFrame;

    for trackIdx = find([vehicleTracks.missed] == 0)

        vehicleBox = vehicleTracks(trackIdx).bbox;

        left = max(1, floor(vehicleBox(1)));
        top = max(1, floor(vehicleBox(2)));

        right = min(frameW, ceil(vehicleBox(1) + vehicleBox(3)));
        bottom = min(frameH, ceil(vehicleBox(2) + vehicleBox(4)));

        if right <= left || bottom <= top
            continue;
        end
        if mod(frameCount, plateEvery) == 0 || ...
                strcmp(vehicleTracks(trackIdx).plate, 'Detecting...')

            carCrop = currentFrame(top:bottom, left:right, :);

            foundPlate = recognizePlate( ...
                carCrop, plateTemplateGray, charDatabase);

            if ~isempty(foundPlate)
                vehicleTracks(trackIdx).plate = foundPlate;
            end
        end
        annotatedFrame = insertShape(annotatedFrame, 'Rectangle', vehicleBox, ...
            'Color', 'green', 'LineWidth', 3);
        labelText = sprintf('ID %d | %.1f pixel/s', ...
            vehicleTracks(trackIdx).id, vehicleTracks(trackIdx).speed);

        labelY = min(frameH - 25, bottom + 2);

        annotatedFrame = insertText(annotatedFrame, ...
            [left, labelY], labelText, ...
            'FontSize', 14, ...
            'TextColor', 'green', ...
            'BoxColor', 'black', ...
            'BoxOpacity', 0.7);
        annotatedFrame = insertText(annotatedFrame, ...
            [left, max(1, top - 25)], vehicleTracks(trackIdx).plate, ...
            'FontSize', 16, ...
            'TextColor', 'white', ...
            'BoxColor', 'green', ...
            'BoxOpacity', 0.8);
    end
    writeVideo(resultWriter, annotatedFrame);
    imshow(annotatedFrame);
    title(sprintf('Processing frame %d / %d', ...
        frameCount, frameLimit));

    drawnow limitrate;
end

close(resultWriter);
release(motionDetector);

fprintf('\nProcessing completed.\n');
fprintf('Processed frames: %d\n', frameCount);
fprintf('Output video: %s\n', resultPath);

implay(resultPath);

function plateString = recognizePlate(carCrop, plateTemplateGray, charDatabase)

    plateString = '';

    try
        if size(carCrop, 3) == 3
            carGray = rgb2gray(carCrop);
        else
            carGray = carCrop;
        end

        % Search for the plate template at different scales
        scaleList = [0.5 0.65 0.8 1.0 1.2 1.4];

        topScore = -Inf;
        topX = 0;
        topY = 0;
        topScale = 1;

        for scaleValue = scaleList

            scaledTemplate = imresize(plateTemplateGray, scaleValue);

            if size(scaledTemplate,1) >= size(carGray,1) || ...
                    size(scaledTemplate,2) >= size(carGray,2)
                continue;
            end

            corrMap = normxcorr2(scaledTemplate, carGray);

            [peakScore, peakIdx] = max(corrMap(:));
            [peakRow, peakCol] = ind2sub(size(corrMap), peakIdx);

            if peakScore > topScore
                topScore = peakScore;
                topX = peakCol - size(scaledTemplate,2) + 1;
                topY = peakRow - size(scaledTemplate,1) + 1;
                topScale = scaleValue;
            end
        end

        if topScore < 0.45
            return;
        end
        cropW = min(size(carGray,2), round(350 * topScale));
        cropH = min(size(carGray,1), round(100 * topScale));

        if cropW < 20 || cropH < 10
            return;
        end

        cropX = round(topX - 10 * topScale);
        cropY = round(topY - 12 * topScale);

        cropX = max(1, min(cropX, size(carGray,2)-cropW+1));
        cropY = max(1, min(cropY, size(carGray,1)-cropH+1));

        plateRegion = carGray(cropY:cropY+cropH-1, cropX:cropX+cropW-1);

        plateBinary = ~imbinarize(plateRegion);
        plateBinary = bwareaopen(plateBinary, 20);

        [charLabels, charTotal] = bwlabel(plateBinary);

        if charTotal == 0
            return;
        end

        charProps = regionprops(charLabels, 'BoundingBox', 'Area');

        charBoxes = vertcat(charProps.BoundingBox);
        [~, leftToRight] = sort(charBoxes(:,1));
        isCharacter = [charProps.Area]' >= 15 & ...
            charBoxes(:,3) >= 2 & charBoxes(:,4) >= 5;
        leftToRight = leftToRight(isCharacter(leftToRight));

        templateStack = double(cat(3, charDatabase{1,:}));
        templateCentered = templateStack - mean(mean(templateStack,1),2);
        templateNorm = sqrt(sum(sum(templateCentered.^2,1),2));

        readText = '';

        for charPos = 1:numel(leftToRight)

            compIdx = leftToRight(charPos);
            charBox = charBoxes(compIdx,:);

            left = max(1, floor(charBox(1)));
            top = max(1, floor(charBox(2)));

            right = min(size(plateBinary,2), ...
                ceil(charBox(1) + charBox(3) - 1));

            bottom = min(size(plateBinary,1), ...
                ceil(charBox(2) + charBox(4) - 1));

            charImage = plateBinary(top:bottom, left:right);
            charImage = imresize(charImage, [100 80]);

            charCentered = double(charImage) - mean(double(charImage(:)));
            charScores = reshape(sum(sum(templateCentered.*charCentered,1),2) ./ ...
                (templateNorm * sqrt(sum(charCentered(:).^2))), 1, []);

            [bestCharScore, bestCharIdx] = max(charScores);

            if bestCharScore > 0.45
                readText = [readText, ...
                    cell2mat(charDatabase(2,bestCharIdx))]; %#ok<AGROW>
            end
        end

        plateString = readText;

    catch
        plateString = '';
    end
end
