// Scripts globais (Menu Toggle)
document.addEventListener("DOMContentLoaded", function() {

    // Controle do Menu Lateral
    const sidebarCollapse = document.getElementById('sidebarCollapse');
    const sidebar = document.getElementById('sidebar');

    if (sidebarCollapse) {
        sidebarCollapse.addEventListener('click', function () {
            sidebar.classList.toggle('toggled');
        });
    }

    // Carrega a página de cidadãos por padrão se estiver no index
    const pageContainer = document.getElementById('page-container');
    if (pageContainer) {
        loadModule('dashboard');
    }
});

// Cache global para não ficar baixando o HTML ou os dados toda hora
const moduleCacheHTML = {};

// Sistema simples de roteamento de módulos (SPA - Single Page Application)
function loadModule(moduleName) {
    // Atualiza menu ativo
    document.querySelectorAll('#sidebar ul li').forEach(el => el.classList.remove('active'));
    const navItem = document.getElementById('nav-' + moduleName);
    if(navItem) navItem.classList.add('active');

    const container = document.getElementById('page-container');

    // Se já temos o HTML na memória, apenas mostra ele e chama a função de desenhar a tabela
    if (moduleCacheHTML[moduleName]) {
        container.innerHTML = moduleCacheHTML[moduleName];

        // Se for o módulo de cidadãos e os dados já estiverem no cache global, desenha a tabela rápido
        if(moduleName === 'cidadaos' && window.renderUsersTable) {
            window.renderUsersTable();
        }

        // Se for o módulo de alertas e os dados já estiverem no cache global, desenha a tabela rápido
        if(moduleName === 'alertas' && window.renderAlertsTable) {
            window.renderAlertsTable();
        }

        if(moduleName === 'dashboard' && window.renderDashboardTable) {
            window.renderDashboardTable();
        }

        if(moduleName === 'mapa' && window.renderMap) {
            window.renderMap();
        }
        return;
    }

    // Carrega o conteúdo HTML do módulo
    fetch(`pages/${moduleName}.html`)
        .then(response => {
            if (!response.ok) throw new Error("Módulo não encontrado");
            return response.text();
        })
        .then(html => {
            // Guarda o HTML na memória para a próxima vez
            moduleCacheHTML[moduleName] = html;
            container.innerHTML = html;

            // Procura e executa os scripts injetados no HTML carregado
            // (Isso corrige o problema do navegador ignorar scripts dentro de fetch)
            const scripts = container.querySelectorAll("script");
            scripts.forEach(oldScript => {
                const newScript = document.createElement("script");
                Array.from(oldScript.attributes).forEach(attr => newScript.setAttribute(attr.name, attr.value));
                newScript.appendChild(document.createTextNode(oldScript.innerHTML));
                oldScript.parentNode.replaceChild(newScript, oldScript);
            });

        })
        .catch(err => {
            document.getElementById('page-container').innerHTML = `
                <div class="alert alert-danger m-4">
                    <h4>Módulo em desenvolvimento</h4>
                    <p>A tela '${moduleName}' ainda não foi implementada.</p>
                </div>
            `;
        });
}
