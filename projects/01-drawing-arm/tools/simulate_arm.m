function [result, strokes] = simulate_arm(drawing, varargin)
%SIMULATE_ARM Simule en 3D le bras qui dessine (projet 01) avec les calculs du firmware.
%
%   simulate_arm                  trace le carré de 40 mm (commande square du pilote)
%   simulate_arm('stickman')      bonhomme en quatre traits
%   simulate_arm('corners')       un point au centre puis aux quatre coins (essai E3)
%   simulate_arm('path -20 70 20 70 20 110')
%                                 mêmes commandes que le moniteur série (path, xy,
%                                 square, home), séparées par ; ou par des retours à la ligne
%   simulate_arm('dessin.txt')    fichier de commandes, ou un point « x y » par ligne
%                                 avec une ligne vide entre deux traits
%   simulate_arm('logo.png')      contours d’une image (PNG, JPEG…), voir image_to_strokes
%   simulate_arm({[x1 y1; x2 y2; ...], ...})
%                                 traits en millimètres, origine à l’axe de l’épaule
%
%   Options, par paires nom-valeur :
%     'Speed', 1             facteur de vitesse de l’animation (1 = temps réel)
%     'Video', 'carre.mp4'   enregistre l’animation en vidéo MPEG-4
%     'Animate', true        false : calcule la trajectoire sans l’afficher
%     'Plots', true          trace les angles, les impulsions et la vitesse à la fin
%     'Simplify', 1          part des triangles STL conservés à l’affichage (0 à 1)
%     'Lengths', [80 60]     longueurs L1 et L2 en mm, pour explorer une autre géométrie
%     'Zone', [-50 50 57 122]   zone de dessin [xmin xmax ymin ymax] en mm
%
%   sim = simulate_arm(...) renvoie une structure échantillonnée toutes les 30 ms,
%   comme le pilote : temps, points commandés et atteints, angles, impulsions,
%   état du stylo et phase. struct2table(sim) la convertit en table.
%   [sim, strokes] = simulate_arm(...) renvoie aussi les traits vérifiés, en mm
%   (send_drawing les envoie au vrai bras).
%
%   simulate_arm('selftest') compare les calculs à docs/test-logs/path-comparison.csv,
%   produit par le code C++ du firmware (tools/compare-paths.cpp).
%
%   Les constantes sont lues dans firmware/drawing_arm/config.h. La simulation est
%   cinématique : elle ignore le jeu des engrenages, la zone morte des servos, la
%   flexion des bras et les vibrations. Voir tools/README.md.

%   SPDX-FileCopyrightText: 2026 Rodrigue GASORE
%   SPDX-License-Identifier: GPL-3.0-or-later

    if nargin < 1 || isempty(drawing)
        drawing = 'square';
    end
    if isstring(drawing)
        drawing = char(drawing);
    end
    opts = parseOptions(varargin);
    toolsDir = fileparts(mfilename('fullpath'));
    projectDir = fileparts(toolsDir);

    if ischar(drawing) && strcmpi(strtrim(drawing), 'selftest')
        report = selfTest(fullfile(projectDir, 'docs', 'test-logs', 'path-comparison.csv'));
        if nargout > 0
            result = report;
        end
        strokes = {};
        return
    end

    cfg = firmwareConfig(fullfile(projectDir, 'firmware', 'drawing_arm', 'config.h'));
    if ~isempty(opts.Lengths)
        cfg.UPPER_ARM_LENGTH_MM = opts.Lengths(1);
        cfg.FOREARM_LENGTH_MM = opts.Lengths(2);
    end
    if ~isempty(opts.Zone)
        cfg.ZONE_MM = opts.Zone(:).';
    end
    if ~isempty(opts.Lengths) || ~isempty(opts.Zone)
        % Le point de repos du pilote peut sortir d’une autre géométrie : départ au centre de la zone.
        if ~solvePose(cfg.HOME_POINT, cfg)
            cfg.HOME_POINT = [mean(cfg.ZONE_MM(1:2)), mean(cfg.ZONE_MM(3:4))];
            fprintf('Point de repos hors de la géométrie essayée : départ en (%g ; %g).\n', cfg.HOME_POINT);
        end
    end

    strokes = readDrawing(drawing, cfg);
    sim = planDrawing(strokes, cfg);
    printSummary(sim, cfg, numel(strokes));
    if opts.Animate
        animate(sim, strokes, cfg, opts, projectDir);
    end
    if opts.Plots
        plotProfiles(sim);
    end
    if nargout > 0
        result = sim;
    end
end

% --- Options et constantes -----------------------------------------------------

function opts = parseOptions(args)
    opts = struct('Speed', 1, 'Video', '', 'Animate', true, 'Plots', true, ...
                  'Simplify', 1, 'Lengths', [], 'Zone', []);
    if mod(numel(args), 2) ~= 0
        error('simulate_arm:options', 'Les options vont par paires nom-valeur.');
    end
    names = fieldnames(opts);
    for k = 1:2:numel(args)
        key = args{k};
        if isstring(key)
            key = char(key);
        end
        match = names(strcmpi(names, key));
        if isempty(match)
            error('simulate_arm:options', 'Option inconnue : %s.', key);
        end
        value = args{k + 1};
        if isstring(value)
            value = char(value);
        end
        opts.(match{1}) = value;
    end
    if ~(isnumeric(opts.Speed) && isscalar(opts.Speed) && opts.Speed > 0)
        error('simulate_arm:options', 'Speed doit être un nombre positif.');
    end
    if ~(isnumeric(opts.Simplify) && isscalar(opts.Simplify) && opts.Simplify > 0 && opts.Simplify <= 1)
        error('simulate_arm:options', 'Simplify doit être compris entre 0 (exclu) et 1.');
    end
    if ~isempty(opts.Lengths) && ~(isnumeric(opts.Lengths) && numel(opts.Lengths) == 2 && all(opts.Lengths > 0))
        error('simulate_arm:options', 'Lengths attend deux longueurs positives [L1 L2] en mm.');
    end
    if ~isempty(opts.Zone) && ~(isnumeric(opts.Zone) && numel(opts.Zone) == 4 ...
            && opts.Zone(1) < opts.Zone(2) && opts.Zone(3) < opts.Zone(4))
        error('simulate_arm:options', 'Zone attend [xmin xmax ymin ymax] en mm.');
    end
end

function cfg = nominalConfig()
    % Valeurs de config.h quand la simulation a été écrite (essais E1 à faire).
    cfg.UPPER_ARM_LENGTH_MM = 80;
    cfg.FOREARM_LENGTH_MM = 60;
    cfg.SHOULDER_MIN_DEG = 0;
    cfg.SHOULDER_MAX_DEG = 180;
    cfg.ELBOW_MIN_DEG = 20;
    cfg.ELBOW_MAX_DEG = 150;
    cfg.HOME_POINT = [0 90];
    cfg.SHOULDER_CALIBRATION = [544 2400 40];  % impulsion à 0°, à 180°, décalage de montage
    cfg.ELBOW_CALIBRATION = [544 2400 3];
    cfg.PEN_CALIBRATION = [544 2400 0];
    cfg.MAX_STEP_MM = 0.5;
    cfg.STEP_PERIOD_MS = 30;
    cfg.PEN_SETTLE_MS = 150;
    cfg.DRAW_SPEED_MM_S = 16;
    cfg.ACCEL_MM_S2 = 64;
    cfg.SAFE_MIN_US = 500;
    cfg.SAFE_MAX_US = 2500;
    cfg.PEN_DOWN_US = 1500;
    cfg.PEN_UP_US = 1665;
    cfg.SHOULDER_MID_US = 0;
    cfg.ELBOW_MID_US = 0;
    cfg.SHOULDER_TRIM_US = 0;
    cfg.ELBOW_TRIM_US = 0;
    % Zone de Plot::inside() dans motion.h, écrite en dur dans le firmware.
    cfg.ZONE_MM = [-50 50 57 122];
    cfg.source = 'valeurs intégrées à simulate_arm.m';
end

function cfg = firmwareConfig(configPath)
    cfg = nominalConfig();
    if exist(configPath, 'file') ~= 2
        warning('simulate_arm:config', 'config.h introuvable : valeurs intégrées au script utilisées.');
        return
    end
    header = regexprep(fileread(configPath), '//[^\n]*', '');
    scalars = {'MAX_STEP_MM', 'STEP_PERIOD_MS', 'PEN_SETTLE_MS', 'DRAW_SPEED_MM_S', ...
               'ACCEL_MM_S2', 'SAFE_MIN_US', 'SAFE_MAX_US', 'PEN_DOWN_US', 'PEN_UP_US', ...
               'SHOULDER_MID_US', 'ELBOW_MID_US', 'SHOULDER_TRIM_US', 'ELBOW_TRIM_US'};
    for k = 1:numel(scalars)
        value = readScalar(header, scalars{k});
        if ~isnan(value)
            cfg.(scalars{k}) = value;
        end
    end
    arm = readList(header, 'ARM');
    if numel(arm) == 6
        cfg.UPPER_ARM_LENGTH_MM = arm(1);
        cfg.FOREARM_LENGTH_MM = arm(2);
        cfg.SHOULDER_MIN_DEG = arm(3);
        cfg.SHOULDER_MAX_DEG = arm(4);
        cfg.ELBOW_MIN_DEG = arm(5);
        cfg.ELBOW_MAX_DEG = arm(6);
    end
    home = readList(header, 'HOME_POINT');
    if numel(home) == 2
        cfg.HOME_POINT = home(:).';
    end
    calibrations = {'SHOULDER_CALIBRATION', 'ELBOW_CALIBRATION', 'PEN_CALIBRATION'};
    for k = 1:numel(calibrations)
        values = readList(header, calibrations{k});
        if numel(values) == 3
            cfg.(calibrations{k}) = values(:).';
        end
    end
    if cfg.SHOULDER_TRIM_US ~= 0 || cfg.ELBOW_TRIM_US ~= 0
        % La correction compense un jeu que la simulation ne modélise pas.
        warning('simulate_arm:trim', 'La simulation ignore SHOULDER_TRIM_US et ELBOW_TRIM_US.');
    end
    cfg.source = configPath;
end

function value = readScalar(header, name)
    token = regexp(header, ['(?:^|[^\w])' name '\s*=\s*([-+]?[0-9.]+(?:[eE][-+]?\d+)?)'], 'tokens', 'once');
    if isempty(token)
        value = NaN;
    else
        value = str2double(token{1});
    end
end

function values = readList(header, name)
    token = regexp(header, ['(?:^|[^\w])' name '\s*=\s*\{([^}]*)\}'], 'tokens', 'once');
    if isempty(token)
        values = [];
        return
    end
    values = str2double(regexp(token{1}, '[-+]?\d+(?:\.\d+)?', 'match'));
end

% --- Dessins ---------------------------------------------------------------------

function strokes = readDrawing(drawing, cfg)
    if iscell(drawing)
        strokes = drawing;
    elseif isnumeric(drawing)
        strokes = {drawing};
    elseif ischar(drawing)
        switch lower(strtrim(drawing))
            case 'square'
                strokes = {squareStroke()};
            case 'stickman'
                strokes = stickmanStrokes();
            case 'corners'
                strokes = cornerStrokes(cfg);
            otherwise
                if exist(drawing, 'file') == 2
                    [~, ~, extension] = fileparts(drawing);
                    if any(strcmpi(extension, {'.png', '.jpg', '.jpeg', '.bmp', '.gif', '.tif', '.tiff'}))
                        % Une image : ses contours deviennent les traits (image_to_strokes.m).
                        strokes = image_to_strokes(drawing, 'Zone', cfg.ZONE_MM, 'Start', cfg.HOME_POINT);
                    else
                        strokes = readDrawingFile(drawing, cfg);
                    end
                else
                    strokes = parseCommands(regexp(drawing, '[;\n]', 'split'), cfg);
                end
        end
    else
        error('simulate_arm:drawing', 'Dessin non reconnu : texte, fichier ou cellule de traits N×2.');
    end
    if isempty(strokes)
        error('simulate_arm:drawing', 'Le dessin ne contient aucun trait.');
    end
    for k = 1:numel(strokes)
        stroke = strokes{k};
        if ~isnumeric(stroke) || isempty(stroke) || size(stroke, 2) ~= 2 || any(~isfinite(stroke(:)))
            error('simulate_arm:drawing', 'Le trait %d doit être une matrice N×2 de coordonnées en mm.', k);
        end
        strokes{k} = double(stroke);
    end
end

function stroke = squareStroke()
    % Même carré que la commande square de controller.h.
    stroke = [-20 70; 20 70; 20 110; -20 110; -20 70];
end

function strokes = stickmanStrokes()
    angles = linspace(-90, 270, 25).';
    head = [8 * cosd(angles), 108 + 8 * sind(angles)];
    strokes = {head, [0 100; 0 78], [-15 92; 15 92], [-12 60; 0 78; 12 60]};
end

function strokes = cornerStrokes(cfg)
    zone = cfg.ZONE_MM;
    center = [mean(zone(1:2)) mean(zone(3:4))];
    points = [center; zone(1) zone(3); zone(2) zone(3); zone(2) zone(4); zone(1) zone(4); center];
    strokes = cell(1, size(points, 1));
    for k = 1:size(points, 1)
        % path x y x y : le stylo marque un point, comme pour l’essai E6.
        strokes{k} = [points(k, :); points(k, :)];
    end
end

function strokes = readDrawingFile(filePath, cfg)
    textLines = regexp(fileread(filePath), '\r?\n', 'split');
    first = '';
    for k = 1:numel(textLines)
        entry = strtrim(textLines{k});
        if ~isempty(entry) && entry(1) ~= '#' && entry(1) ~= '%'
            first = entry;
            break
        end
    end
    if ~isempty(first) && isletter(first(1))
        strokes = parseCommands(textLines, cfg);
        return
    end
    % Format de simulate.cpp (voir square.txt) : un point « x y » par ligne,
    % une ligne vide entre deux traits.
    strokes = {};
    current = zeros(0, 2);
    for k = 1:numel(textLines)
        entry = strtrim(textLines{k});
        if isempty(entry)
            if ~isempty(current)
                strokes{end + 1} = current; %#ok<AGROW>
                current = zeros(0, 2);
            end
            continue
        end
        if entry(1) == '#' || entry(1) == '%'
            continue
        end
        values = str2double(regexp(entry, '[\s,;]+', 'split'));
        if numel(values) ~= 2 || any(isnan(values))
            error('simulate_arm:file', 'Ligne %d illisible : « %s ».', k, entry);
        end
        current(end + 1, :) = values; %#ok<AGROW>
    end
    if ~isempty(current)
        strokes{end + 1} = current;
    end
end

function strokes = parseCommands(textLines, cfg)
    strokes = {};
    for k = 1:numel(textLines)
        entry = strtrim(textLines{k});
        if isempty(entry) || entry(1) == '#' || entry(1) == '%'
            continue
        end
        words = strsplit(entry);
        values = str2double(words(2:end));
        switch lower(words{1})
            case 'path'
                if numel(values) < 4 || numel(values) > 320 || mod(numel(values), 2) ~= 0 || any(isnan(values))
                    error('simulate_arm:command', 'path attend de 2 à 160 couples x y : « %s ».', entry);
                end
                strokes{end + 1} = reshape(values, 2, []).'; %#ok<AGROW>
            case 'xy'
                if numel(values) ~= 2 || any(isnan(values))
                    error('simulate_arm:command', 'xy attend un seul point x y : « %s ».', entry);
                end
                strokes{end + 1} = values(:).'; %#ok<AGROW>
            case 'square'
                strokes{end + 1} = squareStroke(); %#ok<AGROW>
            case 'home'
                strokes{end + 1} = cfg.HOME_POINT; %#ok<AGROW>
            otherwise
                error('simulate_arm:command', ...
                      'Commande inconnue : « %s ». Commandes simulées : path, xy, square, home.', entry);
        end
    end
end

% --- Calculs repris du firmware --------------------------------------------------
% kinematics.cpp, Plot::Axis::convert, Plot::State::move et Plot::Segment (motion.h).

function [ok, pose, reason] = solvePose(point, cfg)
    pose = struct();
    ok = false;
    reason = '';
    x = point(1);
    y = point(2);
    zone = cfg.ZONE_MM;
    if ~all(isfinite(point)) || x < zone(1) || x > zone(2) || y < zone(3) || y > zone(4)
        reason = 'hors de la zone de dessin';
        return
    end
    l1 = cfg.UPPER_ARM_LENGTH_MM;
    l2 = cfg.FOREARM_LENGTH_MM;
    % Loi des cosinus : d est le cosinus de l’angle du coude (leçon 4).
    d = (x^2 + y^2 - l1^2 - l2^2) / (2 * l1 * l2);
    if d < -1 || d > 1
        reason = 'hors de portée du bras';
        return
    end
    elbowRad = atan2(sqrt(1 - d^2), d);
    shoulderRad = atan2(y, x) - atan2(l2 * sin(elbowRad), l1 + l2 * cos(elbowRad));
    theta1Deg = shoulderRad * 180 / pi;
    theta2Deg = elbowRad * 180 / pi;
    if theta1Deg < cfg.SHOULDER_MIN_DEG || theta1Deg > cfg.SHOULDER_MAX_DEG ...
            || theta2Deg < cfg.ELBOW_MIN_DEG || theta2Deg > cfg.ELBOW_MAX_DEG
        reason = sprintf('hors des limites des articulations (épaule %.1f°, coude %.1f°)', theta1Deg, theta2Deg);
        return
    end
    [pulse1Us, ok1] = angleToPulse(theta1Deg, cfg.SHOULDER_CALIBRATION, cfg.SHOULDER_MID_US, cfg);
    [pulse2Us, ok2] = angleToPulse(theta2Deg, cfg.ELBOW_CALIBRATION, cfg.ELBOW_MID_US, cfg);
    if ~ok1 || ~ok2
        reason = 'hors de la plage étalonnée des servos';
        return
    end
    % Angles réellement commandés après l’arrondi à la microseconde.
    real1Deg = pulseToAngle(pulse1Us, cfg.SHOULDER_CALIBRATION, cfg.SHOULDER_MID_US);
    real2Deg = pulseToAngle(pulse2Us, cfg.ELBOW_CALIBRATION, cfg.ELBOW_MID_US);
    pose.theta1Deg = theta1Deg;
    pose.theta2Deg = theta2Deg;
    pose.pulse1Us = pulse1Us;
    pose.pulse2Us = pulse2Us;
    pose.real1Deg = real1Deg;
    pose.real2Deg = real2Deg;
    pose.tip = forwardKinematics(real1Deg, real2Deg, cfg);
    ok = true;
end

function [pulseUs, ok] = angleToPulse(angleDeg, cal, midUs, cfg)
    servoDeg = angleDeg + cal(3);
    lo = cal(1);
    hi = cal(2);
    if midUs ~= 0
        mid = midUs;
    else
        mid = (lo + hi) / 2;
    end
    pulseUs = NaN;
    ok = isfinite(servoDeg) && servoDeg >= 0 && servoDeg <= 180 && (mid - lo) * (hi - mid) > 0 ...
         && min(lo, hi) >= cfg.SAFE_MIN_US && max(lo, hi) <= cfg.SAFE_MAX_US;
    if ~ok
        return
    end
    if servoDeg < 90
        nominal = lo + (mid - lo) * servoDeg / 90;
    else
        nominal = mid + (hi - mid) * (servoDeg - 90) / 90;
    end
    if nominal < min(lo, hi) || nominal > max(lo, hi)
        ok = false;
        return
    end
    pulseUs = round(nominal);  % lroundf dans le firmware
end

function angleDeg = pulseToAngle(pulseUs, cal, midUs)
    lo = cal(1);
    hi = cal(2);
    if midUs ~= 0
        mid = midUs;
    else
        mid = (lo + hi) / 2;
    end
    if (pulseUs - mid) * (lo - mid) > 0
        servoDeg = 90 * (pulseUs - lo) / (mid - lo);
    else
        servoDeg = 90 + 90 * (pulseUs - mid) / (hi - mid);
    end
    angleDeg = servoDeg - cal(3);
end

function tip = forwardKinematics(theta1Deg, theta2Deg, cfg)
    a = theta1Deg * pi / 180;
    b = (theta1Deg + theta2Deg) * pi / 180;
    tip = [cfg.UPPER_ARM_LENGTH_MM * cos(a) + cfg.FOREARM_LENGTH_MM * cos(b), ...
           cfg.UPPER_ARM_LENGTH_MM * sin(a) + cfg.FOREARM_LENGTH_MM * sin(b)];
end

function points = segmentPoints(from, to, cfg)
    % Profil trapézoïdal, triangulaire sur les traits courts, arrêt en fin de segment.
    lengthMm = hypot(to(1) - from(1), to(2) - from(2));
    accel = cfg.ACCEL_MM_S2;
    speed = min(cfg.DRAW_SPEED_MM_S, 1000 * cfg.MAX_STEP_MM / cfg.STEP_PERIOD_MS);
    ramp = min(speed / accel, sqrt(lengthMm / accel));
    if lengthMm > 0
        total = ramp + lengthMm / (accel * ramp);
    else
        total = 0;
    end
    count = ceil(total * 1000 / cfg.STEP_PERIOD_MS);
    points = zeros(count, 2);
    for tick = 1:count
        if tick >= count
            points(tick, :) = to;
            continue
        end
        t = total * tick / count;
        if t < ramp
            distance = 0.5 * accel * t^2;
        elseif t > total - ramp
            distance = lengthMm - 0.5 * accel * (total - t)^2;
        else
            distance = accel * ramp * (t - ramp / 2);
        end
        k = min(1, max(0, distance / lengthMm));
        points(tick, :) = from + (to - from) * k;
    end
end

% --- Déroulement d’un dessin, pas de 30 ms comme Controller::advance ----------------

function sim = planDrawing(strokes, cfg)
    point = cfg.HOME_POINT;
    [ok, pose, reason] = solvePose(point, cfg);
    if ~ok
        error('simulate_arm:home', 'Le point de repos (%g ; %g) est refusé : %s.', point(1), point(2), reason);
    end
    rec = newRecord();
    rec = addSample(rec, point, pose, false, 'repos', cfg);
    for s = 1:numel(strokes)
        stroke = strokes{s};
        checkStroke(point, stroke, cfg, s);
        rec = waitPen(rec, point, pose, false, 'levée', cfg);
        [rec, point, pose] = travel(rec, point, stroke(1, :), false, 'déplacement', cfg);
        if size(stroke, 1) >= 2
            rec = waitPen(rec, point, pose, true, 'pose', cfg);
            for k = 2:size(stroke, 1)
                [rec, point, pose] = travel(rec, point, stroke(k, :), true, 'tracé', cfg);
            end
        end
        rec = waitPen(rec, point, pose, false, 'fin', cfg);
    end
    sim = finishRecord(rec, cfg);
end

function checkStroke(point, stroke, cfg, index)
    % Comme Plot::validate : tout le trajet est vérifié avant le premier mouvement.
    if size(stroke, 1) > 160
        error('simulate_arm:stroke', ...
              'Le trait %d compte %d points, le pilote en accepte 160 au plus : découpe-le.', ...
              index, size(stroke, 1));
    end
    from = point;
    for k = 1:size(stroke, 1)
        samples = [segmentPoints(from, stroke(k, :), cfg); stroke(k, :)];
        for j = 1:size(samples, 1)
            [ok, ~, reason] = solvePose(samples(j, :), cfg);
            if ~ok
                error('simulate_arm:stroke', ...
                      'Trait %d refusé, comme le ferait le pilote : le point (%.1f ; %.1f) est %s.', ...
                      index, samples(j, 1), samples(j, 2), reason);
            end
        end
        from = stroke(k, :);
    end
end

function rec = newRecord()
    empty = zeros(0, 1);
    rec = struct('timeS', empty, 'xCmdMm', empty, 'yCmdMm', empty, 'xMm', empty, 'yMm', empty, ...
                 'theta1Deg', empty, 'theta2Deg', empty, 'realTheta1Deg', empty, ...
                 'realTheta2Deg', empty, 'pulse1Us', empty, 'pulse2Us', empty, 'penDown', false(0, 1));
    rec.phase = {};
end

function rec = addSample(rec, point, pose, penDown, phase, cfg)
    if isempty(rec.timeS)
        timeS = 0;
    else
        timeS = rec.timeS(end) + cfg.STEP_PERIOD_MS / 1000;
    end
    rec.timeS(end + 1, 1) = timeS;
    rec.xCmdMm(end + 1, 1) = point(1);
    rec.yCmdMm(end + 1, 1) = point(2);
    rec.xMm(end + 1, 1) = pose.tip(1);
    rec.yMm(end + 1, 1) = pose.tip(2);
    rec.theta1Deg(end + 1, 1) = pose.theta1Deg;
    rec.theta2Deg(end + 1, 1) = pose.theta2Deg;
    rec.realTheta1Deg(end + 1, 1) = pose.real1Deg;
    rec.realTheta2Deg(end + 1, 1) = pose.real2Deg;
    rec.pulse1Us(end + 1, 1) = pose.pulse1Us;
    rec.pulse2Us(end + 1, 1) = pose.pulse2Us;
    rec.penDown(end + 1, 1) = penDown;
    rec.phase{end + 1, 1} = phase;
end

function rec = waitPen(rec, point, pose, penDown, phase, cfg)
    % Commande du servo S3 puis attente PEN_SETTLE_MS.
    count = max(1, round(cfg.PEN_SETTLE_MS / cfg.STEP_PERIOD_MS));
    for k = 1:count
        rec = addSample(rec, point, pose, penDown, phase, cfg);
    end
end

function [rec, point, pose] = travel(rec, point, target, penDown, phase, cfg)
    points = segmentPoints(point, target, cfg);
    for k = 1:size(points, 1)
        [ok, pose, reason] = solvePose(points(k, :), cfg);
        if ~ok
            error('simulate_arm:pose', 'Point (%.2f ; %.2f) refusé : %s.', points(k, 1), points(k, 2), reason);
        end
        rec = addSample(rec, points(k, :), pose, penDown, phase, cfg);
    end
    point = target;
    [~, pose] = solvePose(point, cfg);
    % Pas de fin de segment : le pilote enchaîne au pas suivant.
    rec = addSample(rec, point, pose, penDown, phase, cfg);
end

function sim = finishRecord(rec, cfg)
    sim = rec;
    count = numel(rec.timeS);
    liftMax = penLiftMm(cfg);
    step = liftMax / 2;  % la levée prend environ deux pas
    current = liftMax;
    sim.liftMm = zeros(count, 1);
    for k = 1:count
        target = liftMax * ~rec.penDown(k);
        current = current + max(-step, min(step, target - current));
        sim.liftMm(k) = current;
    end
end

function liftMm = penLiftMm(cfg)
    % Levier de 11,5 mm : environ 3,11 mm de course pour 16° (hardware/mechanical-review.md).
    cal = cfg.PEN_CALIBRATION;
    liftDeg = abs(cfg.PEN_UP_US - cfg.PEN_DOWN_US) * 180 / abs(cal(2) - cal(1));
    liftMm = 3.11 * liftDeg / 16;
end

function printSummary(sim, cfg, strokeCount)
    stepMm = hypot(diff(sim.xCmdMm), diff(sim.yCmdMm));
    drawn = sim.penDown(1:end - 1) & sim.penDown(2:end);
    fprintf('\nBras qui dessine · simulation de %d trait(s)\n', strokeCount);
    fprintf('  Durée : %.1f s, %d pas de %g ms\n', sim.timeS(end), numel(sim.timeS), cfg.STEP_PERIOD_MS);
    fprintf('  Longueur tracée : %.0f mm, déplacements stylo levé : %.0f mm\n', ...
            sum(stepMm(drawn)), sum(stepMm(~drawn)));
    fprintf('  Épaule θ1 : %.1f° à %.1f° (limites %g° à %g°)\n', min(sim.theta1Deg), ...
            max(sim.theta1Deg), cfg.SHOULDER_MIN_DEG, cfg.SHOULDER_MAX_DEG);
    fprintf('  Coude θ2 : %.1f° à %.1f° (limites %g° à %g°)\n', min(sim.theta2Deg), ...
            max(sim.theta2Deg), cfg.ELBOW_MIN_DEG, cfg.ELBOW_MAX_DEG);
    fprintf('  Impulsions : S1 de %d à %d µs, S2 de %d à %d µs\n', min(sim.pulse1Us), ...
            max(sim.pulse1Us), min(sim.pulse2Us), max(sim.pulse2Us));
    fprintf('  Vitesse maximale de la pointe : %.1f mm/s\n', max([stepMm; 0]) * 1000 / cfg.STEP_PERIOD_MS);
    fprintf('  Écart dû à l’arrondi des impulsions : %.3f mm au plus\n', ...
            max(hypot(sim.xMm - sim.xCmdMm, sim.yMm - sim.yCmdMm)));
    fprintf('  Constantes : %s\n\n', cfg.source);
end

% --- Vérification contre le code C++ ------------------------------------------------

function report = selfTest(csvPath)
    % Mêmes calculs que tools/compare-paths.cpp, avec la configuration nominale.
    cfg = nominalConfig();
    fid = fopen(csvPath, 'r');
    if fid < 0
        error('simulate_arm:selftest', 'Fichier de référence introuvable : %s', csvPath);
    end
    columns = textscan(fid, '%f %f %f %f %f %f %f %f %f', 'Delimiter', ',', 'HeaderLines', 1);
    fclose(fid);
    data = [columns{:}];
    data = data(data(:, 6) == 1, :);  % xy_mode = 1 : calcul du pilote
    pairs = unique(data(:, 1:4), 'rows', 'stable');
    worst = 0;
    rows = 0;
    mismatched = 0;
    for p = 1:size(pairs, 1)
        from = pairs(p, 1:2);
        to = pairs(p, 3:4);
        reference = data(all(data(:, 1:4) == pairs(p, :), 2), :);
        points = [from; segmentPoints(from, to, cfg)];
        if size(points, 1) ~= size(reference, 1)
            mismatched = mismatched + 1;
            continue
        end
        for k = 1:size(points, 1)
            [ok, pose] = solvePose(points(k, :), cfg);
            if ~ok
                mismatched = mismatched + 1;
                continue
            end
            worst = max(worst, hypot(pose.tip(1) - reference(k, 7), pose.tip(2) - reference(k, 8)));
            rows = rows + 1;
        end
    end
    passed = mismatched == 0 && rows > 0 && worst < 1e-3;
    if passed
        verdict = 'RÉUSSI';
    else
        verdict = 'ÉCHEC';
    end
    fprintf('Autotest %s : %d points comparés au code C++, écart maximal %.6f mm, %d anomalie(s).\n', ...
            verdict, rows, worst, mismatched);
    report = struct('rows', rows, 'maxErrorMm', worst, 'mismatched', mismatched, 'passed', passed);
end

% --- Affichage 3D ----------------------------------------------------------------------

function animate(sim, strokes, cfg, opts, projectDir)
    fig = figure('Name', 'Bras qui dessine · simulation 3D', 'NumberTitle', 'off', 'Color', 'w');
    useLightTheme(fig);
    ax = axes('Parent', fig);
    hold(ax, 'on');
    limits = sceneLimits(cfg);
    drawPaper(ax, cfg, limits);
    for k = 1:numel(strokes)
        if size(strokes{k}, 1) >= 2
            plot3(ax, strokes{k}(:, 1), strokes{k}(:, 2), 0.08 * ones(size(strokes{k}, 1), 1), '--', ...
                  'Color', [0.72 0.74 0.78], 'LineWidth', 0.8);
        end
    end
    scene = buildScene(ax, cfg, opts, projectDir);
    traceX = sim.xMm;
    traceY = sim.yMm;
    traceX(~sim.penDown) = NaN;
    traceY(~sim.penDown) = NaN;
    traceZ = 0.15 * ones(size(traceX));
    scene.trace = plot3(ax, NaN, NaN, NaN, '-', 'Color', [0.05 0.25 0.62], 'LineWidth', 1.6, ...
                        'Marker', '.', 'MarkerSize', 6);
    scene.status = title(ax, '', 'Interpreter', 'none', 'FontWeight', 'normal');
    light('Parent', ax, 'Position', [-150 -220 320], 'Style', 'infinite');
    light('Parent', ax, 'Position', [220 260 180], 'Style', 'infinite');
    daspect(ax, [1 1 1]);
    xlim(ax, limits(1:2));
    ylim(ax, limits(3:4));
    zlim(ax, limits(5:6));
    % Vue de derrière le bras, en plongée : le dessin apparaît à l’endroit, comme sur
    % la page du téléphone. La souris permet de tourner la scène pendant l’animation.
    view(ax, -20, 42);
    grid(ax, 'on');
    xlabel(ax, 'x (mm)');
    ylabel(ax, 'y (mm)');
    zlabel(ax, 'z (mm)');
    traceData = struct('x', traceX, 'y', traceY, 'z', traceZ);
    count = numel(sim.timeS);

    if isempty(opts.Video)
        startTime = tic;
        k = 1;
        while ishandle(fig)
            target = toc(startTime) * opts.Speed;
            while k < count && sim.timeS(k + 1) <= target
                k = k + 1;
            end
            if ~showFrame(fig, scene, sim, traceData, k, cfg) || k >= count
                break
            end
        end
        return
    end

    if exist('VideoWriter', 'class') ~= 8
        error('simulate_arm:video', 'VideoWriter est indisponible : enregistrement vidéo impossible.');
    end
    writer = VideoWriter(opts.Video, 'MPEG-4');
    writer.FrameRate = 30;
    open(writer);
    closer = onCleanup(@() close(writer));
    frameSize = [];
    k = 1;
    for frameTime = 0:(opts.Speed / writer.FrameRate):sim.timeS(end)
        while k < count && sim.timeS(k + 1) <= frameTime
            k = k + 1;
        end
        if ~showFrame(fig, scene, sim, traceData, k, cfg)
            break
        end
        [pixels, frameSize] = videoFrame(fig, frameSize);
        writeVideo(writer, pixels);
    end
    clear closer
    fprintf('Vidéo enregistrée : %s\n', opts.Video);
end

function [pixels, frameSize] = videoFrame(fig, frameSize)
    % H.264 exige des dimensions paires et identiques d’une image à l’autre :
    % on garde celles de la première image, arrondies au pair, et on complète en blanc.
    frame = getframe(fig);
    if isempty(frameSize)
        frameSize = 2 * floor([size(frame.cdata, 1), size(frame.cdata, 2)] / 2);
    end
    rows = min(size(frame.cdata, 1), frameSize(1));
    cols = min(size(frame.cdata, 2), frameSize(2));
    pixels = 255 * ones(frameSize(1), frameSize(2), 3, 'uint8');
    pixels(1:rows, 1:cols, :) = frame.cdata(1:rows, 1:cols, :);
end

function useLightTheme(fig)
    % Depuis R2025a, les figures suivent le thème sombre du bureau : la feuille et les
    % graphiques se lisent mieux en clair. Les versions plus anciennes n’ont pas theme.
    try
        theme(fig, 'light');
    catch
    end
end

function shown = showFrame(fig, scene, sim, traceData, k, cfg)
    % Fermer la fenêtre arrête l’animation proprement, sans message d’erreur.
    shown = false;
    if ~ishandle(fig)
        return
    end
    try
        renderFrame(scene, sim, traceData, k, cfg);
        drawnow;
        shown = true;
    catch err
        if ishandle(fig)
            rethrow(err);
        end
    end
end

function limits = sceneLimits(cfg)
    zone = cfg.ZONE_MM;
    limits = [min(zone(1), -45) - 30, max(zone(2), 45) + 30, -60, zone(4) + 30, 0, 140];
end

function drawPaper(ax, cfg, limits)
    zone = cfg.ZONE_MM;
    patch('Parent', ax, 'XData', limits([1 2 2 1]), 'YData', limits([3 3 4 4]), 'ZData', -0.4 * ones(1, 4), ...
          'FaceColor', [0.93 0.93 0.91], 'EdgeColor', 'none', 'FaceLighting', 'none');
    margin = 10;
    patch('Parent', ax, 'XData', [zone(1) zone(2) zone(2) zone(1)] + [-1 1 1 -1] * margin, ...
          'YData', [zone(3) zone(3) zone(4) zone(4)] + [-1 -1 1 1] * margin, 'ZData', zeros(1, 4), ...
          'FaceColor', [1 1 1], 'EdgeColor', [0.82 0.82 0.82], 'FaceLighting', 'none');
    for x = ceil(zone(1) / 10) * 10:10:zone(2)
        plot3(ax, [x x], zone(3:4), [0.03 0.03], '-', 'Color', [0.86 0.9 0.96]);
    end
    for y = ceil(zone(3) / 10) * 10:10:zone(4)
        plot3(ax, zone(1:2), [y y], [0.03 0.03], '-', 'Color', [0.86 0.9 0.96]);
    end
    plot3(ax, zone([1 2 2 1 1]), zone([3 3 4 4 3]), 0.05 * ones(1, 5), '-', ...
          'Color', [0.2 0.5 0.85], 'LineWidth', 1);
end

function scene = buildScene(ax, cfg, opts, projectDir)
    stlDir = fullfile(projectDir, 'hardware', 'stl');
    nominal = abs(cfg.UPPER_ARM_LENGTH_MM - 80) < 1e-6 && abs(cfg.FOREARM_LENGTH_MM - 60) < 1e-6;
    useStl = nominal && exist(fullfile(stlDir, 'upper-arm.stl'), 'file') == 2;
    if ~useStl
        if nominal
            warning('simulate_arm:stl', 'Pièces STL introuvables dans %s : bras simplifié.', stlDir);
        else
            warning('simulate_arm:stl', 'Les pièces STL correspondent à 80 et 60 mm : bras simplifié.');
        end
    end
    empty = struct('handle', {}, 'vertices', {});
    scene = struct('upper', empty, 'fore', empty, 'pen', empty);
    white = [0.95 0.95 0.96];
    grey = [0.88 0.89 0.91];
    cap = [0.80 0.82 0.85];
    ring = [0.70 0.74 0.78];
    servoBlue = [0.16 0.32 0.62];
    % Repères relevés dans hardware/cad/assembly.FCStd (pose de référence au point (0 ; 90)) :
    % bras U = T(0, 0, 46) Rz(θ1), avant-bras F = U T(80, 0, 34) Rz(θ2),
    % stylo P = F T(60, 0, levée). Chaque STL est replacé dans son repère par une
    % translation, ou un retournement pour les pièces orientées pour l’impression.
    if useStl
        addFixed(ax, stlPart(stlDir, 'base.stl', eye(4), opts), grey);
        addFixed(ax, stlPart(stlDir, 'shoulder-ring.stl', translation([0 0 42.5]), opts), ring);
        scene.upper = addMoving(ax, scene.upper, ...
            stlPart(stlDir, 'upper-arm.stl', eye(4), opts), white);
        scene.upper = addMoving(ax, scene.upper, ...
            stlPart(stlDir, 'joint-cap-x2.stl', translation([0 0 8]), opts), cap);
        scene.upper = addMoving(ax, scene.upper, ...
            stlPart(stlDir, 'elbow-ring.stl', translation([80 0 30.7]), opts), ring);
        scene.fore = addMoving(ax, scene.fore, ...
            stlPart(stlDir, 'forearm.stl', translation([0 0 -30]), opts), white);
        scene.fore = addMoving(ax, scene.fore, ...
            stlPart(stlDir, 'joint-cap-x2.stl', translation([0 0 8]), opts), cap);
        scene.fore = addMoving(ax, scene.fore, ...
            stlPart(stlDir, 'lift-cover.stl', translation([38 -15 -8]) * rotationX(90), opts), white);
        % Servo S3 : corps et oreilles, d’après la CAO (pas de STL pour les pièces achetées).
        scene.fore = addMoving(ax, scene.fore, boxPart([32.1 43.9], [-25.9 -3.9], [3.9 26.1]), servoBlue);
        scene.fore = addMoving(ax, scene.fore, boxPart([32.1 43.9], [-10 -8], [-1.2 31.2]), servoBlue);
        scene.pen = addMoving(ax, scene.pen, ...
            stlPart(stlDir, 'pen-clamp.stl', translation([0 0 23.4]) * rotationX(180), opts), [0.17 0.22 0.30]);
        scene.pen = addMoving(ax, scene.pen, ...
            stlPart(stlDir, 'liner-10.stl', translation([0 0 24.9]) * rotationX(180), opts), [0.25 0.72 0.66]);
        % Vis moletée M3 × 20 et écrou, axe selon y dans le collier.
        screwFrame = translation([15 0 17.4]) * rotationX(-90);
        scene.pen = addMoving(ax, scene.pen, ...
            transformPart(revolvePart([0 1.5 1.5 5 5 0], [-12 -12 8 8 14 14], 24), screwFrame), [0.85 0.62 0.30]);
        scene.pen = addMoving(ax, scene.pen, ...
            transformPart(revolvePart([0 3.17 3.17 0], [-7.75 -7.75 -5.35 -5.35], 6), screwFrame), ...
            [0.62 0.64 0.67]);
    else
        addFixed(ax, revolvePart([0 40 40 0], [0 0 42.5 42.5], 48), grey);
        l1 = cfg.UPPER_ARM_LENGTH_MM;
        l2 = cfg.FOREARM_LENGTH_MM;
        scene.upper = addMoving(ax, scene.upper, boxPart([-12, l1 + 12], [-9 9], [0 30]), white);
        scene.fore = addMoving(ax, scene.fore, boxPart([-12, l2 + 12], [-8 8], [-30 8]), white);
    end
    % Stylo Ø 10 mm, pointe au contact du papier quand la levée est nulle.
    scene.pen = addMoving(ax, scene.pen, revolvePart([0 0.45 5 5 4.5 4.5 2.7 0], ...
                          [-80 -80 -70 48 48 50.2 52 52], 32), [0.20 0.23 0.27]);
end

function addFixed(ax, part, color)
    patch('Parent', ax, 'Faces', part.faces, 'Vertices', part.vertices, 'FaceColor', color, ...
          'EdgeColor', 'none', 'FaceLighting', 'flat', 'BackFaceLighting', 'lit', ...
          'AmbientStrength', 0.45, 'DiffuseStrength', 0.7, 'SpecularStrength', 0.2);
end

function group = addMoving(ax, group, part, color)
    handle = patch('Parent', ax, 'Faces', part.faces, 'Vertices', part.vertices, 'FaceColor', color, ...
                   'EdgeColor', 'none', 'FaceLighting', 'flat', 'BackFaceLighting', 'lit', ...
                   'AmbientStrength', 0.45, 'DiffuseStrength', 0.7, 'SpecularStrength', 0.25);
    group(end + 1) = struct('handle', handle, 'vertices', part.vertices);
end

function renderFrame(scene, sim, traceData, k, cfg)
    upperFrame = jointMatrix([0 0 46], sim.realTheta1Deg(k));
    foreFrame = upperFrame * jointMatrix([cfg.UPPER_ARM_LENGTH_MM 0 34], sim.realTheta2Deg(k));
    penFrame = foreFrame * jointMatrix([cfg.FOREARM_LENGTH_MM 0 sim.liftMm(k)], 0);
    moveGroup(scene.upper, upperFrame);
    moveGroup(scene.fore, foreFrame);
    moveGroup(scene.pen, penFrame);
    set(scene.trace, 'XData', traceData.x(1:k), 'YData', traceData.y(1:k), 'ZData', traceData.z(1:k));
    if sim.penDown(k)
        penState = 'posé';
    else
        penState = 'levé';
    end
    set(scene.status, 'String', sprintf(['t = %5.2f s   θ1 = %6.1f°   θ2 = %6.1f°   ' ...
        'S1 = %4d µs   S2 = %4d µs   stylo %s (%s)'], sim.timeS(k), sim.realTheta1Deg(k), ...
        sim.realTheta2Deg(k), sim.pulse1Us(k), sim.pulse2Us(k), penState, sim.phase{k}));
end

function moveGroup(group, matrix)
    for i = 1:numel(group)
        vertices = group(i).vertices * matrix(1:3, 1:3).' + matrix(1:3, 4).';
        set(group(i).handle, 'Vertices', vertices);
    end
end

function matrix = jointMatrix(offset, angleDeg)
    c = cosd(angleDeg);
    s = sind(angleDeg);
    matrix = [c -s 0 offset(1); s c 0 offset(2); 0 0 1 offset(3); 0 0 0 1];
end

function matrix = translation(offset)
    matrix = jointMatrix(offset, 0);
end

function matrix = rotationX(angleDeg)
    c = cosd(angleDeg);
    s = sind(angleDeg);
    matrix = [1 0 0 0; 0 c -s 0; 0 s c 0; 0 0 0 1];
end

function part = stlPart(stlDir, name, matrix, opts)
    [faces, vertices] = readBinaryStl(fullfile(stlDir, name));
    if opts.Simplify < 1
        [faces, vertices] = reducepatch(faces, vertices, opts.Simplify);
    end
    part = transformPart(struct('faces', faces, 'vertices', vertices), matrix);
end

function part = transformPart(part, matrix)
    part.vertices = part.vertices * matrix(1:3, 1:3).' + matrix(1:3, 4).';
end

function [faces, vertices] = readBinaryStl(filePath)
    fid = fopen(filePath, 'r', 'ieee-le');
    if fid < 0
        error('simulate_arm:stl', 'Impossible d’ouvrir %s.', filePath);
    end
    closer = onCleanup(@() fclose(fid));
    fread(fid, 80, 'uint8');
    count = fread(fid, 1, 'uint32');
    % Par triangle : normale et trois sommets (12 float32), puis 2 octets d’attribut.
    raw = fread(fid, [12, count], '12*float32', 2);
    clear closer
    vertices = reshape(raw(4:12, :), 3, []).';
    [vertices, ~, index] = unique(vertices, 'rows');
    faces = reshape(index, 3, []).';
end

function part = boxPart(xRange, yRange, zRange)
    [x, y, z] = ndgrid(xRange, yRange, zRange);
    vertices = [x(:) y(:) z(:)];
    faces = [1 2 4 3; 5 6 8 7; 1 2 6 5; 3 4 8 7; 1 3 7 5; 2 4 8 6];
    part = struct('faces', faces, 'vertices', vertices);
end

function part = revolvePart(radius, height, sides)
    % Surface de révolution autour de z, profil donné point par point.
    angles = 2 * pi * (0:sides - 1).' / sides;
    rings = numel(radius);
    vertices = zeros(rings * sides, 3);
    for i = 1:rings
        vertices((i - 1) * sides + (1:sides), :) = ...
            [radius(i) * cos(angles), radius(i) * sin(angles), repmat(height(i), sides, 1)];
    end
    faces = zeros((rings - 1) * sides, 4);
    row = 0;
    for i = 1:rings - 1
        for j = 1:sides
            nextIndex = mod(j, sides) + 1;
            row = row + 1;
            faces(row, :) = [(i - 1) * sides + j, (i - 1) * sides + nextIndex, i * sides + nextIndex, ...
                             i * sides + j];
        end
    end
    part = struct('faces', faces, 'vertices', vertices);
end

function plotProfiles(sim)
    fig = figure('Name', 'Bras qui dessine · profils', 'NumberTitle', 'off', 'Color', 'w');
    useLightTheme(fig);
    t = sim.timeS;
    subplot(3, 1, 1);
    plot(t, sim.theta1Deg, t, sim.theta2Deg, 'LineWidth', 1.2);
    grid on;
    ylabel('angle (°)');
    legend('épaule θ1', 'coude θ2', 'Location', 'best');
    title('Angles calculés par la cinématique inverse');
    subplot(3, 1, 2);
    plot(t, sim.pulse1Us, t, sim.pulse2Us, 'LineWidth', 1.2);
    grid on;
    ylabel('impulsion (µs)');
    legend('S1', 'S2', 'Location', 'best');
    title('Impulsions envoyées aux servos');
    subplot(3, 1, 3);
    speed = [0; hypot(diff(sim.xCmdMm), diff(sim.yCmdMm)) ./ diff(t)];
    plot(t, speed, 'LineWidth', 1.2);
    hold on;
    stairs(t, double(sim.penDown) * max([speed; 1]), ':', 'LineWidth', 1);
    grid on;
    xlabel('temps (s)');
    ylabel('vitesse (mm/s)');
    legend('vitesse de la pointe', 'stylo posé', 'Location', 'best');
    title('Profil de vitesse (accélération limitée, arrêt à chaque sommet)');
end
