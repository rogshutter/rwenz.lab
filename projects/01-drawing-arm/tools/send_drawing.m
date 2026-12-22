function report = send_drawing(drawing, varargin)
%SEND_DRAWING Envoie un dessin au vrai bras, trait par trait (projet 01).
%
%   send_drawing('logo.txt', 'Host', '192.168.4.1')   par le Wi-Fi du bras (réseau Rwenz-01)
%   send_drawing('logo.png', 'Host', '192.168.4.1')   une image, convertie par image_to_strokes
%   send_drawing('stickman', 'Port', 'COM5')          par le port série USB
%   send_drawing('logo.txt', 'DryRun', true)          vérifie et liste les commandes, sans bras
%
%   Le dessin s’écrit comme pour simulate_arm : démonstration, commandes du moniteur
%   série, fichier, image ou traits en mm. Il est d’abord vérifié en entier, avec les
%   mêmes contrôles que le pilote. Le pilote n’a pas de file d’attente : chaque trait
%   part en commande path, puis le script attend que le bras soit « Prêt » avant le
%   suivant. Ctrl+C interrompt l’envoi et demande au bras de relever le stylo.
%
%   Options, par paires nom-valeur :
%     'Host', ''          adresse du bras sur son Wi-Fi (192.168.4.1 pour son point d’accès)
%     'Port', ''          port série USB, par exemple 'COM5'
%     'StartAt', 1        reprendre au trait indiqué après une interruption
%     'Home', true        initialiser le bras (home) s’il ne l’est pas encore
%     'Confirm', true     demander confirmation avant le premier mouvement
%     'DryRun', false     vérifier et lister les commandes sans rien envoyer
%     'Transport', []     fonction réponse = f(commande), pour essayer sans bras
%
%   report indique le dernier trait terminé ; après une erreur, le message donne le
%   trait où reprendre avec 'StartAt'.
%
%   Sécurité : garder la coupure de la batterie à portée de main et les doigts hors du
%   volume balayé. Par USB, le 5 V de la carte doit être isolé du rail des servos
%   (firmware/README.md) ; le Wi-Fi évite toute liaison électrique avec l’ordinateur.
%   L’ouverture du port USB redémarre souvent la carte : le bras repart non initialisé.

%   SPDX-FileCopyrightText: 2026 Rodrigue GASORE
%   SPDX-License-Identifier: GPL-3.0-or-later

    if nargin < 1
        error('send_drawing:drawing', 'Indiquer le dessin à envoyer (voir help send_drawing).');
    end
    opts = parseOptions(varargin);
    % Tout le dessin est vérifié avant le premier envoi, comme Plot::validate pour un trait.
    [sim, strokes] = simulate_arm(drawing, 'Animate', false, 'Plots', false);
    commands = strokeCommands(strokes);
    total = numel(commands);
    if opts.StartAt > total
        error('send_drawing:options', 'StartAt dépasse le nombre de traits (%d).', total);
    end
    fprintf('%d trait(s) à envoyer, environ %s de dessin d’après la simulation.\n', ...
            total, formatDuration(sim.timeS(end)));
    report = struct('completed', opts.StartAt - 1, 'total', total, 'elapsedS', 0, 'link', '');

    if opts.DryRun
        for k = opts.StartAt:total
            fprintf('%4d  %s\n', k, abbreviate(commands{k}));
        end
        report.link = 'répétition à blanc';
        return
    end

    [ask, closeLink, label] = openLink(opts);
    state = containers.Map({'moving', 'finished'}, {false, false});
    % Un seul nettoyage, dans cet ordre : stop si l’envoi est interrompu, puis fermeture.
    cleanup = onCleanup(@() finishLink(ask, closeLink, state)); %#ok<NASGU>
    report.link = label;

    try
        status = askWithRetry(ask, 'status');
    catch err
        advice = '';
        if ~isempty(opts.Host)
            advice = ' Vérifier que l’ordinateur est connecté au Wi-Fi Rwenz-01 du bras.';
        elseif ~isempty(opts.Port)
            advice = ' Vérifier le câble et que le pilote tourne sur la carte.';
        end
        error('send_drawing:link', 'Bras injoignable par %s : %s%s', label, sentence(err.message), advice);
    end
    fprintf('Bras joint par %s : %s\n', label, status);
    checkStatus(status);
    if opts.Confirm
        answer = input('Lancer le dessin ? Garde la coupure de la batterie à portée de main. [o/N] ', 's');
        if ~any(strcmpi(strtrim(answer), {'o', 'oui', 'y', 'yes'}))
            fprintf('Envoi annulé.\n');
            return
        end
    end

    state('moving') = true;
    if hasPrefix(status, 'Non initialisé')
        if ~opts.Home
            error('send_drawing:home', 'Bras non initialisé : relancer avec ''Home'', true ou envoyer home.');
        end
        fprintf('Initialisation (home) : la première prise de position peut être brusque.\n');
        expectReply(ask, 'home', {'Initialisation', 'Trajet accepté'}, 'l’initialisation', []);
        waitReady(ask, 20, 'l’initialisation', []);
    end

    started = tic;
    for k = opts.StartAt:total
        strokeStart = tic;
        expectReply(ask, commands{k}, {'Trajet accepté'}, sprintf('le trait %d', k), k);
        waitReady(ask, strokeTimeout(strokes{k}), sprintf('le trait %d', k), k);
        report.completed = k;
        remaining = sim.timeS(end) * (total - k) / total;
        fprintf('Trait %d/%d terminé en %.1f s, reste environ %s.\n', k, total, toc(strokeStart), ...
                formatDuration(remaining));
    end
    state('finished') = true;
    report.elapsedS = toc(started);
    fprintf('Dessin terminé en %s.\n', formatDuration(report.elapsedS));
end

% --- Options ---------------------------------------------------------------------

function opts = parseOptions(args)
    opts = struct('Host', '', 'Port', '', 'StartAt', 1, 'Home', true, 'Confirm', true, ...
                  'DryRun', false, 'Transport', []);
    if mod(numel(args), 2) ~= 0
        error('send_drawing:options', 'Les options vont par paires nom-valeur.');
    end
    names = fieldnames(opts);
    for k = 1:2:numel(args)
        key = args{k};
        if isstring(key)
            key = char(key);
        end
        match = names(strcmpi(names, key));
        if isempty(match)
            error('send_drawing:options', 'Option inconnue : %s.', key);
        end
        value = args{k + 1};
        if isstring(value)
            value = char(value);
        end
        opts.(match{1}) = value;
    end
    if ~(isnumeric(opts.StartAt) && isscalar(opts.StartAt) && opts.StartAt >= 1 && opts.StartAt == floor(opts.StartAt))
        error('send_drawing:options', 'StartAt doit être un numéro de trait (1, 2, 3…).');
    end
    if ~isempty(opts.Transport) && ~isa(opts.Transport, 'function_handle')
        error('send_drawing:options', 'Transport attend une fonction réponse = f(commande).');
    end
end

% --- Liaison avec le bras ------------------------------------------------------------

function [ask, closeLink, label] = openLink(opts)
    choices = ~isempty(opts.Host) + ~isempty(opts.Port) + ~isempty(opts.Transport);
    if choices > 1
        error('send_drawing:link', 'Choisir une seule liaison : Host (Wi-Fi), Port (USB) ou Transport.');
    end
    closeLink = @doNothing;
    if ~isempty(opts.Transport)
        ask = opts.Transport;
        label = 'transport d’essai';
    elseif ~isempty(opts.Host)
        % Même requête que la page du téléphone : POST /cmd avec l’en-tête X-Rwenz.
        % Sans proxy, pour joindre le réseau du bras. Sans « Expect: 100-continue », que
        % MATLAB ajoute d’ordinaire : le pilote n’y répond pas, et chaque requête
        % attendrait une seconde avant de partir.
        uri = matlab.net.URI(['http://' opts.Host '/cmd']);
        httpOptions = matlab.net.http.HTTPOptions('UseProxy', false, 'ConnectTimeout', 5, ...
                                                  'ResponseTimeout', 5);
        header = [matlab.net.http.field.GenericField('X-Rwenz', '1'), ...
                  matlab.net.http.field.GenericField('Expect', ''), ...
                  matlab.net.http.field.ContentTypeField('text/plain; charset=utf-8')];
        ask = @(command) httpAsk(uri, header, httpOptions, command);
        label = sprintf('Wi-Fi (%s)', opts.Host);
    elseif ~isempty(opts.Port)
        fprintf('Par USB, le 5 V de la carte doit être isolé du rail des servos (firmware/README.md).\n');
        port = serialport(opts.Port, 115200, 'Timeout', 5);
        closeLink = @() delete(port);
        configureTerminator(port, 'LF');
        % Beaucoup de cartes ESP32 redémarrent à l’ouverture du port : on laisse passer
        % leurs messages de démarrage avant la première commande.
        waitForQuiet(port, 0.8, 2, 8);
        ask = @(command) serialAsk(port, command);
        label = sprintf('port série %s', opts.Port);
    else
        available = '';
        try
            available = strjoin(cellstr(serialportlist('available')), ', ');
        catch
        end
        if isempty(available)
            available = 'aucun';
        end
        error('send_drawing:link', ['Indiquer comment joindre le bras : "Host", "192.168.4.1" ' ...
              'par son Wi-Fi Rwenz-01, ou "Port" pour l’USB. Ports série disponibles : %s.'], available);
    end
end

function doNothing()
end

function reply = httpAsk(uri, header, httpOptions, command)
    request = matlab.net.http.RequestMessage('POST', header, matlab.net.http.MessageBody(command));
    response = send(request, uri, httpOptions);
    reply = '';
    if ~isempty(response.Body) && ~isempty(response.Body.Data)
        reply = normalizeReply(string(response.Body.Data));
    end
    if response.StatusCode ~= matlab.net.http.StatusCode.OK
        error('send_drawing:http', 'Le bras a répondu %d : « %s ».', double(response.StatusCode), reply);
    end
end

function waitForQuiet(port, quietS, minimumS, maximumS)
    started = tic;
    lastData = tic;
    while toc(started) < maximumS
        if port.NumBytesAvailable > 0
            read(port, port.NumBytesAvailable, 'uint8');
            lastData = tic;
        elseif toc(started) >= minimumS && toc(lastData) >= quietS
            return
        end
        pause(0.05);
    end
end

function reply = serialAsk(port, command)
    flush(port, 'input');  % ignorer les lignes en attente : démarrage, réponses non lues
    writeline(port, command);
    line = readline(port);
    if isempty(line)
        error('send_drawing:serial', 'Pas de réponse du bras sur le port série.');
    end
    reply = normalizeReply(line);
end

function reply = normalizeReply(reply)
    % Le pilote répond en UTF-8. Si les octets arrivent un par un, on les redécode.
    reply = strtrim(char(reply));
    if ~isempty(reply) && all(double(reply) < 256) && any(double(reply) > 127)
        decoded = native2unicode(uint8(reply), 'UTF-8');
        if ~any(double(decoded) == 65533)
            reply = decoded;
        end
    end
end

function finishLink(ask, closeLink, state)
    if state('moving') && ~state('finished')
        try
            askWithRetry(ask, 'stop');
            fprintf('Envoi interrompu : arrêt demandé au bras, le stylo se relève.\n');
        catch
            fprintf('Impossible d’envoyer stop : couper l’alimentation si le bras bouge encore.\n');
        end
    end
    closeLink();
end

% --- Dialogue avec le pilote -----------------------------------------------------------

function reply = askWithRetry(ask, command)
    % « Occupé » : le pilote n’a pas obtenu son verrou en 150 ms, il suffit de réessayer.
    % Une requête status ou stop perdue (Wi-Fi capricieux) se renvoie sans risque ; un
    % trait, non, car le bras l’a peut-être déjà reçu.
    repeatable = any(strcmp(command, {'status', 'stop'}));
    failures = 0;
    busy = 0;
    while true
        try
            reply = ask(command);
        catch err
            failures = failures + 1;
            if ~repeatable || failures >= 3
                rethrow(err);
            end
            pause(0.5);
            continue
        end
        busy = busy + 1;
        if ~hasPrefix(reply, 'Occupé') || busy >= 5
            return
        end
        pause(0.2);
    end
end

function reply = askOrExplain(ask, command, what, resumeAt)
    try
        reply = askWithRetry(ask, command);
    catch err
        error('send_drawing:link', 'Liaison perdue pendant %s : %s%s', what, sentence(err.message), resumeHint(resumeAt));
    end
end

function text = sentence(text)
    % Message terminé par un point, pour enchaîner sur le conseil qui suit.
    text = strtrim(char(text));
    if ~isempty(text) && ~any(text(end) == '.!?»')
        text = [text '.'];
    end
end

function expectReply(ask, command, accepted, what, resumeAt)
    reply = askOrExplain(ask, command, what, resumeAt);
    for k = 1:numel(accepted)
        if hasPrefix(reply, accepted{k})
            return
        end
    end
    error('send_drawing:refused', 'Le bras a refusé %s : « %s ».%s', what, reply, resumeHint(resumeAt));
end

function waitReady(ask, timeoutS, what, resumeAt)
    started = tic;
    pause(0.3);
    while true
        status = askOrExplain(ask, 'status', what, resumeAt);
        if hasPrefix(status, 'Prêt')
            return
        end
        if hasPrefix(status, 'VERROUILLÉ') || hasPrefix(status, 'Non initialisé')
            error('send_drawing:stopped', 'Le bras s’est arrêté pendant %s : « %s ».%s', ...
                  what, status, resumeHint(resumeAt));
        end
        if toc(started) > timeoutS
            error('send_drawing:timeout', 'Pas de fin de mouvement après %.0f s pendant %s.%s', ...
                  timeoutS, what, resumeHint(resumeAt));
        end
        pause(0.25);
    end
end

function checkStatus(status)
    if hasPrefix(status, 'VERROUILLÉ')
        error('send_drawing:locked', ...
              'Bras verrouillé (« %s ») : corriger l’alimentation, puis redémarrer le bras.', status);
    end
    if contains(status, 'BATTERIE BASSE')
        error('send_drawing:battery', 'Batterie basse (« %s ») : la recharger avant de dessiner.', status);
    end
    if hasPrefix(status, 'En mouvement')
        error('send_drawing:busy', 'Le bras est déjà en mouvement : attendre qu’il soit prêt.');
    end
    if ~hasPrefix(status, 'Prêt') && ~hasPrefix(status, 'Non initialisé')
        error('send_drawing:status', 'Réponse inattendue du bras : « %s ».', status);
    end
end

function yes = hasPrefix(text, prefix)
    % Comparaison sur les seuls caractères ASCII : robuste à un décodage imparfait des accents.
    text = char(text);
    prefix = char(prefix);
    text = text(double(text) < 128);
    prefix = prefix(double(prefix) < 128);
    yes = strncmp(text, prefix, numel(prefix));
end

function hint = resumeHint(resumeAt)
    if isempty(resumeAt)
        hint = '';
    else
        hint = sprintf(' Corriger, puis reprendre avec l’option StartAt = %d.', resumeAt);
    end
end

% --- Commandes ---------------------------------------------------------------------------

function commands = strokeCommands(strokes)
    commands = cell(1, numel(strokes));
    for k = 1:numel(strokes)
        values = strokes{k}.';
        if size(strokes{k}, 1) == 1
            commands{k} = sprintf('xy %.1f %.1f', values);
        else
            commands{k} = ['path' sprintf(' %.1f', values(:))];
        end
        if numel(commands{k}) > 3200
            error('send_drawing:length', 'Le trait %d dépasse 3200 caractères : le pilote le refuserait.', k);
        end
    end
end

function seconds = strokeTimeout(stroke)
    % Large : déplacement jusqu’au trait, tracé à 16 mm/s au plus et arrêts aux sommets.
    lengthMm = sum(hypot(diff(stroke(:, 1)), diff(stroke(:, 2))));
    seconds = 30 + 3 * (lengthMm / 16 + 0.5 * size(stroke, 1));
end

function text = abbreviate(command)
    if numel(command) <= 72
        text = command;
    else
        points = (numel(regexp(command, '\s+')) ) / 2;
        text = sprintf('%s… (%d points)', command(1:60), round(points));
    end
end

function text = formatDuration(seconds)
    total = round(seconds);
    text = sprintf('%d min %02d s', floor(total / 60), mod(total, 60));
end
