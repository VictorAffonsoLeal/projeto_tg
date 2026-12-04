// Configuração centralizada do Firebase
const firebaseConfig = {
  apiKey: "AIzaSyCCxd5klOnBnROMgZxdW3IIzyB3Z3PFABY",
  authDomain: "projeto-tg-c98c9.firebaseapp.com",
  projectId: "projeto-tg-c98c9",
  storageBucket: "projeto-tg-c98c9.firebasestorage.app",
  messagingSenderId: "1061115790011",
  appId: "1:1061115790011:web:92b1861758676cd5399f9e",
  measurementId: "G-K6TEHD13EF"
};

// Inicializa o Firebase apenas se não estiver inicializado
if (!firebase.apps.length) {
    firebase.initializeApp(firebaseConfig);
    // Ativa o Analytics apenas se estiver rodando num servidor real (evita erros em localhost)
    if (window.location.hostname !== 'localhost' && window.location.hostname !== '127.0.0.1') {
        firebase.analytics();
    }
}
const db = firebase.firestore();

// Teste de conexão: Pede para o Firebase tentar ler 1 documento só pra "acordar" a conexão
db.collection("users").limit(1).get().then(() => {
    console.log("Firebase Conectado e Regras Liberadas!");
}).catch((error) => {
    console.error("ERRO CRÍTICO NO FIREBASE:", error);
});
