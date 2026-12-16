1. Primeira vez neste PC
Clonar o projeto e instalar dependências:

git clone https://github.com/RDSLeite/PAP_Truckway.git
cd PAP_Truckway
flutter run -d chrome
flutter pub get
Configurar nome e email do Git (uma vez por PC):

git config --global user.name "Ruben Alves"
git config --global user.email "o_teu_email@exemplo.com"
Usa o mesmo email da tua conta GitHub, para os commits ficarem associados a ti.

2. Rotina de trabalho (Git)
Ao começar (buscar o código mais recente):

git pull
flutter pub get
Ao acabar (enviar para o GitHub):

git add .
git commit -m "feat: o que fizeste"
git push
Regra: nunca sair de um PC sem git push, nunca começar noutro sem git pull.

3. Setup inicial do projeto (já feito)
Estes comandos foram usados para preparar o projeto. Só são precisos se começares do zero.

Ativar o modo de programador do Windows:

start ms-settings:developers
Criar a estrutura de pastas:

mkdir lib\core\config lib\core\utils lib\core\router lib\features\auth\data lib\features\auth\providers lib\features\auth\presentation\screens lib\features\home
Adicionar os pacotes:

flutter pub add supabase_flutter flutter_riverpod go_router image_picker
flutter pub get
Pacote	Para quê
supabase_flutter	Auth, base de dados, storage e Edge Functions
flutter_riverpod	Gestão de estado
go_router	Navegação
image_picker	Escolher fotos da galeria
No iOS, acrescenta NSPhotoLibraryUsageDescription ao Info.plist para a galeria. No Android não é preciso.

4. Correr no GitHub Codespace (sem PC)
Cria o Codespace no repo (Code → Codespaces → Create codespace on main) e, no terminal:

git clone https://github.com/flutter/flutter.git -b stable ~/flutter
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
flutter config --enable-web
flutter pub get
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080
Depois, no separador Ports, põe a porta 8080 em Public e abre o endereço no Chrome do telemóvel. Carrega em r no terminal para hot reload.

O flutter doctor vai avisar que falta o Android SDK. Podes ignorar, porque só é preciso a parte web.


SB_URL="https://wufviqxudwydfjqwhjei.supabase.co"
SB_KEY="sb_publishable_zjK4LmqG3Ce7PzlW9tfeJA_sHyNWqqJ"
5. Utilizador de teste (criado em Supabase → Authentication → Users → Add user, com Auto Confirm User). Não uses a password real da tua conta.

EM="email_do_utilizador_de_teste"
PW="password_do_utilizador_de_teste"

6. Guardar no vscode para o github as alterações

git push
git push -u origin HEAD