clear; close all; clc;

% Scenario 2 comparison animation: growing curves
% Place this script in the same folder as the CSV files, or modify dataDir.
%
% Effect:
%   1) Draw complete curves as faded background.
%   2) Animate foreground curves from t = 0 to t = t_end.
%   3) Keep Proposed Method (green) on the top layer when curves overlap.
%   4) Show safety boundary h = 0, but do NOT include it in the legend.
%   5) Export MP4 video and final-frame PNG.

%% ===================== 1) Locate data folder =====================
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir)
    dataDir = pwd;
else
    dataDir = scriptDir;
end

%% ===================== 2) Method configuration =====================
methods = struct([]);

methods(1).name       = 'Proposed Method';
methods(1).curveFile  = 'curve_data_fastslow_ACBF.csv';
methods(1).pairFile   = 'ha_all_pairs_fastslow_ACBF.csv';
methods(1).color      = [0.00, 0.60, 0.00];   % green
methods(1).bgColor    = [0.78, 0.92, 0.78];   % light green

methods(2).name       = 'Direct CBF Method';
methods(2).curveFile  = 'curve_data_fastslow_DIRCBF.csv';
methods(2).pairFile   = 'hE_all_pairs_fastslow_DIRCBF.csv';
methods(2).color      = [1.00, 0.00, 0.00];   % red
methods(2).bgColor    = [1.00, 0.78, 0.78];   % light red

methods(3).name       = 'APF-based Method';
methods(3).curveFile  = 'curve_data_fastslow_APF.csv';
methods(3).pairFile   = 'hE_all_pairs_fastslow_APF.csv';
methods(3).color      = [0.00, 0.20, 1.00];   % blue
methods(3).bgColor    = [0.78, 0.84, 1.00];   % light blue

methods(4).name       = 'MPC-Based Method';
methods(4).curveFile  = 'curve_data_fastslow_MPC.csv';
methods(4).pairFile   = 'ha_all_pairs_fastslow_MPC.csv';
methods(4).color      = [0.00, 0.00, 0.00];   % black
methods(4).bgColor    = [0.75, 0.75, 0.75];   % light gray

nMethods = numel(methods);

% Draw order. Proposed Method is plotted last so green stays above overlaps.
plotOrder = [2, 3, 4, 1];

%% ===================== 3) Video settings =====================
videoFile = fullfile(dataDir, 'scenario2_comparison_animation_growing_curves.mp4');
finalPng  = fullfile(dataDir, 'scenario2_comparison_animation_growing_curves_final.png');

frameRate = 30;
videoDuration = 12;
nVideoFrames = round(frameRate * videoDuration);
videoQuality = 100;
showTimeTitle = false;

%% ===================== 4) Load data =====================
for k = 1:nMethods
    curvePath = fullfile(dataDir, methods(k).curveFile);
    pairPath  = fullfile(dataDir, methods(k).pairFile);

    if ~exist(curvePath, 'file')
        error('Cannot find curve file:\n  %s', curvePath);
    end
    if ~exist(pairPath, 'file')
        error('Cannot find pair file:\n  %s', pairPath);
    end

    curveTbl = readtable(curvePath);
    pairTbl  = readtable(pairPath);

    methods(k).tCurve = curveTbl.t(:);
    methods(k).tPair  = pairTbl.t(:);
    methods(k).minH   = get_min_h(pairTbl);
    methods(k).err    = get_combined_error_norm(curveTbl, methods(k).name);

    methods(k).minH = methods(k).minH(:);
    methods(k).err  = methods(k).err(:);
end

%% ===================== 5) Build common animation time grid =====================
allT = [];
for k = 1:nMethods
    allT = [allT; methods(k).tCurve(:); methods(k).tPair(:)]; %#ok<AGROW>
end
allT = allT(isfinite(allT));

if isempty(allT)
    error('No valid time data found.');
end

tMin = min(allT);
tMax = max(allT);

tFrame = linspace(tMin, tMax, nVideoFrames);

% If source data is short, avoid duplicated frames due to excessive video frames.
allUniqueT = unique(sort(allT));
if numel(allUniqueT) <= nVideoFrames
    tFrame = allUniqueT(:).';
end

fprintf('Animation frames: %d\n', numel(tFrame));
fprintf('Output video:\n  %s\n\n', videoFile);

%% ===================== 6) Fixed y-limits =====================
allH = [];
allE = [];
for k = 1:nMethods
    allH = [allH; methods(k).minH(:)]; %#ok<AGROW>
    allE = [allE; methods(k).err(:)];  %#ok<AGROW>
end

yLimH = compute_ylim_with_margin(allH, 0.08);
yLimE = compute_ylim_with_margin(allE, 0.08);

% Make sure safety boundary h=0 is visible.
yLimH(1) = min(yLimH(1), -0.02 * max(1, abs(diff(yLimH))));
yLimH(2) = max(yLimH(2),  0.02 * max(1, abs(diff(yLimH))));

%% ===================== 7) Figure style =====================
set(groot, 'defaultAxesFontName', 'Times New Roman');
set(groot, 'defaultTextFontName', 'Times New Roman');
set(groot, 'defaultAxesFontSize', 16);
set(groot, 'defaultTextInterpreter', 'latex');
set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
set(groot, 'defaultLegendInterpreter', 'latex');

fig = figure('Color', 'w', ...
    'Units', 'pixels', ...
    'Position', [100, 100, 900, 720]);

tl = tiledlayout(fig, 2, 1, ...
    'TileSpacing', 'compact', ...
    'Padding', 'compact');

ax1 = nexttile(tl, 1);
hold(ax1, 'on');
box(ax1, 'on');

ax2 = nexttile(tl, 2);
hold(ax2, 'on');
box(ax2, 'on');

format_axes(ax1);
format_axes(ax2);

xlim(ax1, [tMin, tMax]);
xlim(ax2, [tMin, tMax]);
ylim(ax1, yLimH);
ylim(ax2, yLimE);

%% ===================== 8) Faded complete background curves =====================
% Background is drawn first and does not appear in the legend.
for ii = 1:numel(plotOrder)
    k = plotOrder(ii);

    plot(ax1, methods(k).tPair, methods(k).minH, ...
        'Color', methods(k).bgColor, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off');

    plot(ax2, methods(k).tCurve, methods(k).err, ...
        'Color', methods(k).bgColor, ...
        'LineWidth', 1.1, ...
        'HandleVisibility', 'off');
end

% Safety boundary h = 0. Shown in the plot but hidden from legend.
hSafe = plot(ax1, [tMin, tMax], [0, 0], 'k--', ...
    'LineWidth', 1.8, ...
    'HandleVisibility', 'off'); %#ok<NASGU>

%% ===================== 9) Animated foreground objects =====================
fgH1 = gobjects(nMethods, 1);
fgH2 = gobjects(nMethods, 1);
headH1 = gobjects(nMethods, 1);
headH2 = gobjects(nMethods, 1);
legendHandles = gobjects(nMethods, 1);
legendNames = cell(nMethods, 1);

for ii = 1:numel(plotOrder)
    k = plotOrder(ii);

    fgH1(k) = plot(ax1, nan, nan, ...
        'Color', methods(k).color, ...
        'LineWidth', 2.4, ...
        'DisplayName', methods(k).name);

    fgH2(k) = plot(ax2, nan, nan, ...
        'Color', methods(k).color, ...
        'LineWidth', 2.4, ...
        'HandleVisibility', 'off');

    headH1(k) = plot(ax1, nan, nan, 'o', ...
        'Color', methods(k).color, ...
        'MarkerFaceColor', methods(k).color, ...
        'MarkerSize', 5.5, ...
        'HandleVisibility', 'off');

    headH2(k) = plot(ax2, nan, nan, 'o', ...
        'Color', methods(k).color, ...
        'MarkerFaceColor', methods(k).color, ...
        'MarkerSize', 5.5, ...
        'HandleVisibility', 'off');
end

for k = 1:nMethods
    legendHandles(k) = fgH1(k);
    legendNames{k} = methods(k).name;
end

%% ===================== 10) Labels, subfigure marks, legend =====================
xlabel(ax2, '$t~[\mathrm{s}]$', 'Interpreter', 'latex', 'FontSize', 18);
ylabel(ax1, '$\min(h)$', 'Interpreter', 'latex', 'FontSize', 18);
ylabel(ax2, '$\|[e_1^\top,e_2^\top]^\top\|~[\mathrm{m}]$', ...
    'Interpreter', 'latex', 'FontSize', 18);

text(ax1, -0.095, 1.02, '(a)', ...
    'Units', 'normalized', ...
    'Interpreter', 'latex', ...
    'FontSize', 20, ...
    'FontWeight', 'normal');

text(ax2, -0.095, 1.02, '(b)', ...
    'Units', 'normalized', ...
    'Interpreter', 'latex', ...
    'FontSize', 20, ...
    'FontWeight', 'normal');

lgd = legend(ax1, legendHandles, legendNames, ...
    'Orientation', 'horizontal', ...
    'Location', 'northoutside', ...
    'NumColumns', 2, ...
    'Box', 'off');
lgd.Layout.Tile = 'north';

% Important: green Proposed Method remains on top.
bring_proposed_to_top(fgH1, fgH2, headH1, headH2);

drawnow;

%% ===================== 11) Create video writer =====================
vw = VideoWriter(videoFile, 'MPEG-4');
vw.FrameRate = frameRate;
vw.Quality = videoQuality;
open(vw);

%% ===================== 12) Animation loop =====================
for ff = 1:numel(tFrame)
    tNow = tFrame(ff);

    for ii = 1:numel(plotOrder)
        k = plotOrder(ii);

        % Upper subplot: min(h)
        idxH = find(methods(k).tPair <= tNow);
        if ~isempty(idxH)
            set(fgH1(k), ...
                'XData', methods(k).tPair(idxH), ...
                'YData', methods(k).minH(idxH));

            lastH = idxH(end);
            set(headH1(k), ...
                'XData', methods(k).tPair(lastH), ...
                'YData', methods(k).minH(lastH));
        end

        % Lower subplot: combined tracking error
        idxE = find(methods(k).tCurve <= tNow);
        if ~isempty(idxE)
            set(fgH2(k), ...
                'XData', methods(k).tCurve(idxE), ...
                'YData', methods(k).err(idxE));

            lastE = idxE(end);
            set(headH2(k), ...
                'XData', methods(k).tCurve(lastE), ...
                'YData', methods(k).err(lastE));
        end
    end

    % Keep Proposed Method on top at every frame.
    bring_proposed_to_top(fgH1, fgH2, headH1, headH2);

    if showTimeTitle
        title(tl, sprintf('$t = %.2f~\\mathrm{s}$', tNow), ...
            'Interpreter', 'latex', ...
            'FontSize', 18, ...
            'FontWeight', 'normal');
    else
        title(tl, '');
    end

    drawnow;
    writeVideo(vw, getframe(fig));

    if mod(ff, max(1, round(numel(tFrame)/10))) == 0
        fprintf('Writing video: %d / %d frames\n', ff, numel(tFrame));
    end
end

close(vw);

fprintf('\nSaved video to:\n  %s\n', videoFile);

%% ===================== 13) Export final frame =====================
exportgraphics(fig, finalPng, 'Resolution', 300);
fprintf('Saved final frame to:\n  %s\n', finalPng);

%% ==========================================================
% Local functions
% ==========================================================
function min_h = get_min_h(tbl)
    varNames = tbl.Properties.VariableNames;
    pairMask = ~strcmp(varNames, 't');
    pairData = tbl{:, pairMask};
    min_h = min(pairData, [], 2);
end

function e_inst = get_combined_error_norm(tbl, methodName)
    varNames = tbl.Properties.VariableNames;

    % Preferred definition: stack the two arm position errors together and
    % compute the instantaneous Euclidean norm of the combined 6D error.
    compNames = {'ep1_x', 'ep1_y', 'ep1_z', 'ep2_x', 'ep2_y', 'ep2_z'};
    if all(ismember(compNames, varNames))
        e_stack = tbl{:, compNames};
        e_inst = sqrt(sum(e_stack.^2, 2));
        return;
    end

    % Fallback: combine the two end-effector error norms directly.
    if ismember('ep1_norm', varNames) && ismember('ep2_norm', varNames)
        e_inst = sqrt(tbl.ep1_norm.^2 + tbl.ep2_norm.^2);
        warning(['Using sqrt(ep1_norm^2 + ep2_norm^2) as the combined ', ...
                 'instantaneous error for ', methodName, '.']);
        return;
    end

    error(['Cannot build the combined instantaneous error for ', methodName, ...
           '. Required columns are missing.']);
end

function yLim = compute_ylim_with_margin(y, ratio)
    y = y(:);
    y = y(isfinite(y));

    if isempty(y)
        yLim = [-1, 1];
        return;
    end

    yMin = min(y);
    yMax = max(y);
    yRange = yMax - yMin;

    if yRange <= eps
        yRange = max(1, abs(yMax));
    end

    yLim = [yMin - ratio*yRange, yMax + ratio*yRange];
end

function format_axes(ax)
    set(ax, ...
        'LineWidth', 1.8, ...
        'FontSize', 16, ...
        'FontName', 'Times New Roman', ...
        'TickLabelInterpreter', 'latex', ...
        'XMinorTick', 'on', ...
        'YMinorTick', 'on', ...
        'TickDir', 'in', ...
        'TickLength', [0.020, 0.020], ...
        'Box', 'on', ...
        'Layer', 'top');
end

function bring_proposed_to_top(fgH1, fgH2, headH1, headH2)
    % Proposed Method is methods(1), i.e., the green curve.
    if isgraphics(fgH1(1));   uistack(fgH1(1), 'top');   end
    if isgraphics(fgH2(1));   uistack(fgH2(1), 'top');   end
    if isgraphics(headH1(1)); uistack(headH1(1), 'top'); end
    if isgraphics(headH2(1)); uistack(headH2(1), 'top'); end
end
