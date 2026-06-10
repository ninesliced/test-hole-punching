// /create_lobby --> Code
// /change_settings
// /join_lobby/:code
// /list_public_sessions

const PORT = 9999

const dgram = require('dgram');
const server = dgram.createSocket('udp4');
let waitingPlayers = []; // Liste pour stocker les joueurs en attente

server.on('listening', () => {
    const address = server.address();
    console.log(`[VPS] Serveur de Hole Punching actif sur ${address.address}:${address.port}`);
});

server.on('message', (msg, rinfo) => {
    try {
        // 1. On décode la requête JSON reçue de Godot
        const data = JSON.parse(msg.toString());

        // 2. Traitement de la requête "register"
        if (data.type === 'register') {
            console.log(`[INSCRIPTION] Joueur détecté : ${rinfo.address}:${rinfo.port}`);

            // On enregistre ses coordonnées publiques (fournies par rinfo)
            const newPlayer = {
                ip: rinfo.address,
                port: rinfo.port
            };

            waitingPlayers.push(newPlayer);

            // 3. Si on a 2 joueurs, on déclenche la mise en relation
            if (waitingPlayers.length === 2) {
                const playerA = waitingPlayers[0];
                const playerB = waitingPlayers[1];

                console.log(`[MATCH] Paire trouvée ! Envoi des coordonnées...`);

                // Envoi des infos de B au Joueur A (A sera le Host)
                const responseToA = JSON.stringify({
                    type: 'connect',
                    target_ip: playerB.ip,
                    target_port: playerB.port,
                    is_host: true
                });
                server.send(responseToA, playerA.port, playerA.ip);

                // Envoi des infos de A au Joueur B (B sera le Client)
                const responseToB = JSON.stringify({
                    type: 'connect',
                    target_ip: playerA.ip,
                    target_port: playerA.port,
                    is_host: false
                });
                server.send(responseToB, playerB.port, playerB.ip);

                // On vide la liste d'attente pour le prochain duo
                waitingPlayers = [];
            }
        }
    } catch (error) {
        console.error("[ERREUR] Paquet malformé reçu :", msg.toString());
    }
});

// Lancement du serveur sur le port choisi
server.bind(PORT);

