;;; init.el --- My Minimal Emacs Config -*- lexical-binding: t -*-

;;; Commentary:
;; Centaur Emacs inspired minimal configuration.
;; Uses leaf.el for package management.
;; Designed for emacs --daemon usage.

;;; Code:

;; ============================================================================
;; Leaf.el Bootstrap
;; ============================================================================

(eval-and-compile
  (customize-set-variable
   'package-archives '(("melpa"  . "https://melpa.org/packages/")
                       ("gnu"    . "https://elpa.gnu.org/packages/")
                       ("nongnu" . "https://elpa.nongnu.org/nongnu/")))
  (package-initialize)

  (unless (package-installed-p 'leaf)
    (package-refresh-contents)
    (package-install 'leaf))

  (leaf leaf-keywords
    :ensure t
    :init
    (leaf blackout :ensure t)
    :config
    (leaf-keywords-init)))

;; ============================================================================
;; Environment (exec-path-from-shell)
;; ============================================================================

(leaf exec-path-from-shell
  :ensure t
  :config
  (exec-path-from-shell-initialize))

;; ============================================================================
;; Basic Settings
;; ============================================================================

(leaf *basic-settings
  :config
  (setq user-full-name "knwoop"
        user-mail-address "")

  ;; UTF-8
  (prefer-coding-system 'utf-8)
  (set-default-coding-systems 'utf-8)
  (set-terminal-coding-system 'utf-8)
  (set-keyboard-coding-system 'utf-8)

  ;; Basic behaviors
  (setq inhibit-startup-message t
        inhibit-startup-echo-area-message t
        initial-scratch-message nil
        ring-bell-function 'ignore
        use-short-answers t
        confirm-kill-emacs 'y-or-n-p)

  ;; Scrolling
  (setq scroll-margin 3
        scroll-conservatively 101
        scroll-preserve-screen-position t
        auto-window-vscroll nil)

  ;; Parentheses
  (show-paren-mode 1)
  (setq show-paren-delay 0)

  ;; Auto revert
  (global-auto-revert-mode 1)
  (setq auto-revert-interval 5
        auto-revert-check-vc-info nil
        global-auto-revert-non-file-buffers t)

  ;; Backup & autosave
  (setq make-backup-files nil
        auto-save-default nil
        create-lockfiles nil)

  ;; Indentation
  (setq-default indent-tabs-mode nil
                tab-width 4)

  ;; Editing
  (electric-pair-mode 1)
  (delete-selection-mode 1)
  (save-place-mode 1)

  ;; Recent files
  (recentf-mode 1)
  (setq recentf-max-saved-items 200
        recentf-exclude '("/tmp/" "/ssh:" "/sudo:"))

  ;; History
  (savehist-mode 1)
  (setq history-length 1000
        savehist-save-minibuffer-history t)

  ;; Misc
  (setq custom-file (locate-user-emacs-file "custom.el"))
  (setq uniquify-buffer-name-style 'forward)

  ;; Tabs
  (setq tab-bar-show 1)
  (global-tab-line-mode 1)
  (setq tab-line-new-button-show nil
        tab-line-close-button-show nil)

  ;; Whitespace
  (setq-default show-trailing-whitespace nil)
  (add-hook 'before-save-hook #'delete-trailing-whitespace))

;; ============================================================================
;; Daemon / Server Settings
;; ============================================================================

(leaf *daemon-settings
  :config
  (defun my/setup-frame (frame)
    "Setup FRAME when created from daemon."
    (with-selected-frame frame
      (when (display-graphic-p frame)
        (set-face-attribute 'default nil
                            :family "HackGen Console NF"
                            :height 140)
        (set-fontset-font t 'japanese-jisx0208
                          (font-spec :family "HackGen Console NF")))))

  (if (daemonp)
      (add-hook 'after-make-frame-functions #'my/setup-frame)
    (my/setup-frame (selected-frame)))

  ;; Replace dired with project-find-file when opening a directory via emacsclient
  (defun my/server-replace-dired ()
    "Replace dired with project-find-file when directory opened via emacsclient."
    (when (derived-mode-p 'dired-mode)
      (let ((dir default-directory))
        (run-at-time 0.1 nil
                     (lambda ()
                       (let ((default-directory dir))
                         (if (project-current)
                             (project-find-file)
                           (find-file dir))))))))

  (add-hook 'server-switch-hook #'my/server-replace-dired))

;; ============================================================================
;; Clipboard (macOS)
;; ============================================================================

(leaf *clipboard
  :config
  (setq select-enable-clipboard t
        select-enable-primary t)

  (when (eq system-type 'darwin)
    (defun my/copy-to-osx (text &optional push)
      "Copy TEXT to macOS clipboard via pbcopy."
      (let ((process-connection-type nil))
        (let ((proc (start-process "pbcopy" nil "pbcopy")))
          (process-send-string proc text)
          (process-send-eof proc))))

    (defun my/paste-from-osx ()
      "Paste from macOS clipboard via pbpaste."
      (shell-command-to-string "pbpaste"))

    (unless (display-graphic-p)
      (setq interprogram-cut-function #'my/copy-to-osx
            interprogram-paste-function #'my/paste-from-osx))))

;; ============================================================================
;; UI / Theme
;; ============================================================================

(leaf doom-themes
  :ensure t
  :config
  (load-theme 'doom-molokai t)
  (doom-themes-visual-bell-config)
  (doom-themes-org-config))

(leaf doom-modeline
  :ensure t
  :hook (after-init-hook . doom-modeline-mode)
  :setq
  (doom-modeline-height . 25)
  (doom-modeline-bar-width . 3)
  (doom-modeline-icon . nil)
  (doom-modeline-major-mode-icon . nil)
  (doom-modeline-buffer-file-name-style . 'file-name)
  (doom-modeline-buffer-encoding . nil)
  (doom-modeline-vcs-max-length . 20))

;; ============================================================================
;; Completion (Vertico + Corfu)
;; ============================================================================

(leaf vertico
  :ensure t
  :hook (after-init-hook . vertico-mode)
  :setq
  (vertico-count . 15)
  (vertico-cycle . t)
  (vertico-resize . nil))

(leaf vertico-directory
  :after vertico
  :ensure nil
  :require t
  :bind
  (vertico-map
   ("RET"   . vertico-directory-enter)
   ("DEL"   . vertico-directory-delete-char)
   ("M-DEL" . vertico-directory-delete-word))
  :hook (rfn-eshadow-update-overlay-hook . vertico-directory-tidy))

(leaf orderless
  :ensure t
  :setq
  (completion-styles . '(orderless basic))
  (completion-category-defaults . nil)
  (completion-category-overrides . '((file (styles partial-completion)))))

(leaf marginalia
  :ensure t
  :hook (after-init-hook . marginalia-mode))

(leaf consult
  :ensure t
  :bind
  (("C-s"     . consult-line)
   ("C-x b"   . consult-buffer)
   ("C-x C-r" . consult-recent-file)
   ("M-g g"   . consult-goto-line)
   ("M-g M-g" . consult-goto-line)
   ("M-s r"   . consult-ripgrep)
   ("M-s f"   . consult-find)
   ("M-y"     . consult-yank-pop))
  :setq
  (consult-async-min-input . 2))

(leaf embark
  :ensure t
  :bind
  (("C-."   . embark-act)
   ("C-;"   . embark-dwim)
   ("C-h B" . embark-bindings)))

(leaf embark-consult
  :ensure t
  :after embark consult
  :require t
  :hook (embark-collect-mode-hook . consult-preview-at-point-mode))

(leaf corfu
  :ensure t
  :require t
  :setq
  (corfu-auto . t)
  (corfu-auto-delay . 0.2)
  (corfu-auto-prefix . 1)
  (corfu-cycle . t)
  (corfu-preselect . 'prompt)
  :config
  (global-corfu-mode 1)
  (defun corfu-enable-in-minibuffer ()
    "Enable Corfu in the minibuffer."
    (when (local-variable-p 'completion-at-point-functions)
      (setq-local corfu-auto nil)
      (corfu-mode 1)))
  (add-hook 'minibuffer-setup-hook #'corfu-enable-in-minibuffer))

;; Emacs 31 draws corfu's popup as a tty child frame natively.
(leaf corfu-terminal
  :unless (featurep 'tty-child-frames)
  :ensure t
  :after corfu
  :config
  (unless (display-graphic-p)
    (corfu-terminal-mode 1)))

(leaf cape
  :ensure t
  :config
  (add-to-list 'completion-at-point-functions #'cape-dabbrev t)
  (add-to-list 'completion-at-point-functions #'cape-file t))

;; ============================================================================
;; LSP Mode
;; ============================================================================

(defun my/lsp-deferred-unless-json ()
  "Start lsp unless the buffer is a JSON mode.
json-mode derives from js-mode, so js-mode-hook would otherwise start a
JavaScript language server on JSON files."
  (unless (derived-mode-p 'json-mode)
    (lsp-deferred)))

(leaf lsp-mode
  :ensure t
  :commands (lsp lsp-deferred)
  :hook ((go-mode-hook         . lsp-deferred)
         (go-ts-mode-hook      . lsp-deferred)
         (typescript-ts-mode-hook . lsp-deferred)
         (tsx-ts-mode-hook     . lsp-deferred)
         (js-ts-mode-hook      . lsp-deferred)
         (js-mode-hook         . my/lsp-deferred-unless-json)
         (python-mode-hook     . lsp-deferred)
         (python-ts-mode-hook  . lsp-deferred)
         (rust-mode-hook       . lsp-deferred)
         (rust-ts-mode-hook    . lsp-deferred)
         (lsp-mode-hook        . lsp-completion-mode)
         (lsp-mode-hook        . lsp-enable-which-key-integration))
  :init
  (setq read-process-output-max (* 1024 1024))
  :setq
  (lsp-keymap-prefix . "C-c l")
  (lsp-idle-delay . 0.5)
  (lsp-log-io . nil)
  (lsp-keep-workspace-alive . nil)
  (lsp-enable-file-watchers . nil)
  (lsp-enable-folding . nil)
  (lsp-enable-symbol-highlighting . t)
  (lsp-enable-text-document-color . nil)
  (lsp-enable-indentation . nil)
  (lsp-enable-on-type-formatting . nil)
  (lsp-completion-provider . :none)
  (lsp-completion-show-detail . t)
  (lsp-completion-show-kind . t)
  (lsp-signature-auto-activate . nil)
  (lsp-signature-render-documentation . nil)
  (lsp-headerline-breadcrumb-enable . t)
  (lsp-headerline-breadcrumb-segments . '(project file symbols))
  (lsp-lens-enable . nil)
  (lsp-semantic-tokens-enable . nil)
  (lsp-diagnostics-provider . :flymake)
  (lsp-modeline-code-actions-enable . nil)
  (lsp-modeline-diagnostics-enable . nil)
  (lsp-modeline-workspace-status-enable . nil)
  (lsp-eslint-auto-fix-on-save . t)
  (lsp-eslint-run . "onSave")
  (lsp-go-gopls-server-args . '("-remote=auto"))
  :config
  (defun my/lsp-mode-setup-completion ()
    (setf (alist-get 'styles (alist-get 'lsp-capf completion-category-defaults))
          '(orderless)))
  (add-hook 'lsp-completion-mode-hook #'my/lsp-mode-setup-completion))

(leaf lsp-ui
  :ensure t
  :hook (lsp-mode-hook . lsp-ui-mode)
  :setq
  (lsp-ui-sideline-enable . t)
  (lsp-ui-sideline-show-diagnostics . t)
  (lsp-ui-sideline-show-hover . nil)
  (lsp-ui-sideline-show-code-actions . t)
  (lsp-ui-sideline-delay . 0.2)
  (lsp-ui-peek-enable . t)
  (lsp-ui-peek-show-directory . t)
  (lsp-ui-doc-enable . nil)
  (lsp-ui-doc-delay . 0.5)
  (lsp-ui-doc-position . 'at-point)
  (lsp-ui-doc-show-with-cursor . nil)
  (lsp-ui-doc-show-with-mouse . nil)
  :bind
  (lsp-ui-mode-map
   ("M-." . lsp-ui-peek-find-definitions)
   ("M-?" . lsp-ui-peek-find-references)
   ("C-c l d" . lsp-ui-doc-glance)))

;; ============================================================================
;; Tree-sitter (Emacs 29+)
;; ============================================================================

(leaf treesit-auto
  :ensure t
  :when (and (>= emacs-major-version 29)
             (fboundp 'treesit-available-p)
             (treesit-available-p))
  :init
  (setq treesit-auto-install 'prompt)
  :config
  (treesit-auto-add-to-auto-mode-alist 'all)
  :global-minor-mode global-treesit-auto-mode)

;; ============================================================================
;; Programming Languages
;; ============================================================================

;; ----------------------------------------------------------------------------
;; Go
;; ----------------------------------------------------------------------------

(leaf go-ts-mode
  :init
  (setq go-ts-mode-indent-offset 4)
  :hook
  (go-ts-mode-hook . (lambda ()
                       (setq tab-width 4
                             indent-tabs-mode t)))
  :config
  (add-hook 'before-save-hook
            (lambda ()
              (when (derived-mode-p 'go-ts-mode)
                (lsp-format-buffer)
                (lsp-organize-imports)))))

(leaf go-mode
  :ensure t
  :unless (and (fboundp 'treesit-available-p) (treesit-available-p))
  :mode "\\.go\\'"
  :hook
  (go-mode-hook . (lambda ()
                    (setq tab-width 4
                          indent-tabs-mode t)))
  :config
  (add-hook 'before-save-hook
            (lambda ()
              (when (derived-mode-p 'go-mode)
                (lsp-format-buffer)
                (lsp-organize-imports)))))

(leaf gotest
  :ensure t
  :commands (go-test-current-test
             go-test-current-file
             go-test-current-project
             go-test-current-benchmark
             go-test-current-coverage
             go-run)
  :init
  (defun my/go-test-keybindings ()
    "Set up keybindings for gotest."
    (local-set-key (kbd "C-c t t") #'go-test-current-test)
    (local-set-key (kbd "C-c t f") #'go-test-current-file)
    (local-set-key (kbd "C-c t p") #'go-test-current-project)
    (local-set-key (kbd "C-c t b") #'go-test-current-benchmark)
    (local-set-key (kbd "C-c t c") #'go-test-current-coverage)
    (local-set-key (kbd "C-c t x") #'go-run))
  :hook
  ((go-mode-hook go-ts-mode-hook) . my/go-test-keybindings)
  :setq
  (go-test-verbose . t)
  :config
  (define-key go-test-mode-map (kbd "q") #'quit-window))

(leaf go-tag
  :ensure t
  :bind
  (go-ts-mode-map
   ("C-c t a" . go-tag-add)
   ("C-c t r" . go-tag-remove)))

;; ----------------------------------------------------------------------------
;; TypeScript / JavaScript
;; ----------------------------------------------------------------------------

(leaf typescript-ts-mode
  :mode (("\\.ts\\'" . typescript-ts-mode)
         ("\\.mts\\'" . typescript-ts-mode)
         ("\\.cts\\'" . typescript-ts-mode))
  :init
  (setq typescript-ts-mode-indent-offset 2))

(leaf tsx-ts-mode
  :mode "\\.tsx\\'"
  :init
  (setq typescript-ts-mode-indent-offset 2))

(leaf js-ts-mode
  :mode (("\\.js\\'" . js-ts-mode)
         ("\\.mjs\\'" . js-ts-mode)
         ("\\.cjs\\'" . js-ts-mode)
         ("\\.jsx\\'" . js-ts-mode))
  :init
  (setq js-indent-level 2))

(leaf add-node-modules-path
  :ensure t
  :hook ((typescript-ts-mode-hook . add-node-modules-path)
         (tsx-ts-mode-hook . add-node-modules-path)
         (js-ts-mode-hook . add-node-modules-path)
         (js-mode-hook . add-node-modules-path)
         (json-ts-mode-hook . add-node-modules-path)
         (json-mode-hook . add-node-modules-path)))

;; ts-ls (typescript-language-server) is installed standalone via mise's
;; `npm:' backend, which does NOT pull in the `typescript' package that
;; provides tsserver -- and mise isolates each npm tool in its own dir, so
;; ts-ls can't resolve a sibling global typescript via node module lookup.
;; Worse, lsp-mode derives ts-ls's `tsserver.path' from `(:system "tsserver")',
;; which now resolves to the mise *shim* (a launcher script, not the real
;; .../typescript/lib/tsserver.js) and so fails ts-ls's validation -- which is
;; why merely installing typescript globally is not enough.
;;
;; Point ts-ls at the real lib through `fallbackPath' instead: a project's own
;; node_modules/typescript still wins (workspace version is tried before the
;; fallback), and the invalid shim `:path' is ignored. This only covers buffers
;; without a local install. Provide the global lib with `mise use -g npm:typescript'.
(defun my/mise-typescript-tsserver-js ()
  "Path to tsserver.js from the mise-managed global typescript, or nil."
  (let ((latest (expand-file-name
                 "~/.local/share/mise/installs/npm-typescript/latest/lib/node_modules/typescript/lib/tsserver.js")))
    (or (and (file-exists-p latest) latest)
        (car (last (file-expand-wildcards
                    (expand-file-name
                     "~/.local/share/mise/installs/npm-typescript/*/lib/node_modules/typescript/lib/tsserver.js")))))))

(with-eval-after-load 'lsp-javascript
  (when-let ((tsserver-js (my/mise-typescript-tsserver-js)))
    (setq lsp-clients-typescript-tsserver (list :fallbackPath tsserver-js))))

;; oxlint: diagnostics / code actions via `oxlint --lsp'. lsp-mode has no
;; built-in client, so register one that runs the project's own oxlint
;; (node_modules/.bin) — it reads the nearest .oxlintrc.json. It runs as an
;; add-on next to ts-ls, and only in projects that have oxlint installed.
(defun my/oxlint-bin ()
  "Path to the project's node_modules/.bin/oxlint above `default-directory', or nil."
  (when-let ((root (locate-dominating-file default-directory "node_modules/.bin/oxlint")))
    (expand-file-name "node_modules/.bin/oxlint" root)))

(with-eval-after-load 'lsp-mode
  (lsp-register-client
   (make-lsp-client
    :new-connection (lsp-stdio-connection
                     (lambda () (list (my/oxlint-bin) "--lsp"))
                     (lambda () (my/oxlint-bin)))
    :activation-fn (lsp-activate-on "typescript" "typescriptreact"
                                    "javascript" "javascriptreact")
    :server-id 'oxlint
    :priority -1
    :add-on? t)))

;; emmet-ls is a snippet expander, never a primary language server:
;; run it as an add-on so lsp-mode doesn't prompt to pick one server.
(with-eval-after-load 'lsp-emmet
  (require 'cl-lib)
  (when-let ((c (gethash 'emmet-ls lsp-clients)))
    (setf (cl-struct-slot-value 'lsp--client 'add-on? c) t)))

;; ----------------------------------------------------------------------------
;; Rust
;; ----------------------------------------------------------------------------

(leaf rust-mode
  :ensure t
  :mode "\\.rs\\'"
  :setq
  (rust-format-on-save . t)
  :config
  (add-hook 'before-save-hook
            (lambda ()
              (when (and (derived-mode-p 'rust-mode)
                         (bound-and-true-p lsp-mode))
                (lsp-format-buffer)))))

(leaf cargo
  :ensure t
  :hook (rust-mode-hook . cargo-minor-mode))

(with-eval-after-load 'cargo
  (define-key cargo-minor-mode-map (kbd "C-c C-c C-b") #'cargo-process-build)
  (define-key cargo-minor-mode-map (kbd "C-c C-c C-r") #'cargo-process-run)
  (define-key cargo-minor-mode-map (kbd "C-c C-c C-t") #'cargo-process-test)
  (define-key cargo-minor-mode-map (kbd "C-c C-c C-c") #'cargo-process-check)
  (define-key cargo-minor-mode-map (kbd "C-c C-c C-l") #'cargo-process-clippy))

;; ----------------------------------------------------------------------------
;; Python
;; ----------------------------------------------------------------------------

(leaf python
  :mode (("\\.py\\'" . python-ts-mode))
  :init
  (setq python-indent-offset 4)
  :config
  (when (executable-find "ipython")
    (setq python-shell-interpreter "ipython"
          python-shell-interpreter-args "-i --simple-prompt")))

(leaf pyvenv
  :ensure t
  :hook (python-ts-mode-hook . pyvenv-tracking-mode)
  :config
  (defun my/auto-activate-venv ()
    "Automatically activate Python virtual environment."
    (let* ((root (or (locate-dominating-file default-directory ".venv")
                     (locate-dominating-file default-directory "venv")))
           (venv-path (when root
                        (cond
                         ((file-directory-p (expand-file-name ".venv" root))
                          (expand-file-name ".venv" root))
                         ((file-directory-p (expand-file-name "venv" root))
                          (expand-file-name "venv" root))))))
      (when venv-path
        (pyvenv-activate venv-path))))
  (add-hook 'python-ts-mode-hook #'my/auto-activate-venv))

;; ----------------------------------------------------------------------------
;; Other Languages
;; ----------------------------------------------------------------------------

(leaf yaml-mode
  :ensure t
  :mode "\\.ya?ml\\'")

(leaf json-mode
  :ensure t
  :mode "\\.json\\'"
  ;; oxlint / oxfmt configs allow comments (JSONC).
  ("/\\.ox\\(lint\\|fmt\\)rc\\.json\\'" . jsonc-mode)
  :init
  (setq js-indent-level 2)
  :config
  ;; Loading json-mode pushes its own entries to the front of
  ;; auto-mode-alist; move the JSONC entry back ahead of them.
  (let ((entry '("/\\.ox\\(lint\\|fmt\\)rc\\.json\\'" . jsonc-mode)))
    (setq auto-mode-alist (cons entry (delete entry auto-mode-alist)))))

(leaf markdown-mode
  :ensure t
  :mode (("README\\.md\\'" . gfm-mode)
         ("\\.md\\'"       . markdown-mode)
         ("\\.markdown\\'" . markdown-mode))
  :bind (:markdown-mode-map
         ("C-c C-c p" . my/markdown-preview))
  :config
  (defun my/markdown-preview ()
    "Preview current markdown file with mo."
    (interactive)
    (shell-command (format "mo --open %s" (shell-quote-argument (buffer-file-name))))))

(defun my/git-diff-preview ()
  "Preview git diff via udm and mo in a browser."
  (interactive)
  (shell-command "mo --shutdown 2>/dev/null; git diff | udm --stat | mo"))

(global-set-key (kbd "C-c d f") #'my/git-diff-preview)

(leaf dockerfile-mode
  :ensure t
  :mode "Dockerfile\\'")

(leaf terraform-mode
  :ensure t
  :mode "\\.tf\\'")

(leaf protobuf-mode
  :ensure t
  :mode "\\.proto\\'"
  :hook
  (protobuf-mode-hook . lsp-deferred)
  (protobuf-mode-hook . (lambda ()
                          (setq-local c-basic-offset 2)
                          (setq-local tab-width 2)
                          (setq-local indent-tabs-mode nil)
                          (c-set-offset 'inclass 2))))

(leaf swift-mode
  :ensure t
  :mode "\\.swift\\'"
  :hook (swift-mode-hook . lsp-deferred)
  :setq
  (swift-mode:basic-offset . 4))

(leaf lsp-java
  :ensure t
  :hook (java-mode-hook . lsp-deferred)
  :setq
  (lsp-java-save-actions-organize-imports . t))

(leaf kotlin-mode
  :ensure t
  :mode "\\.kt\\'"
  :hook (kotlin-mode-hook . lsp-deferred)
  :setq
  (kotlin-tab-width . 4))

;; ----------------------------------------------------------------------------
;; Formatting (apheleia)
;; ----------------------------------------------------------------------------

(leaf apheleia
  :ensure t
  :hook (after-init-hook . apheleia-global-mode)
  :config
  ;; Prettier / oxfmt
  (setf (alist-get 'prettier apheleia-formatters)
        '("npx" "prettier" "--stdin-filepath" filepath))
  ;; oxfmt resolves .oxfmtrc.json from --stdin-filepath (not the cwd), so
  ;; the package's config is honored however Emacs spawns it.
  ;; apheleia-npx runs the project's node_modules/.bin/oxfmt.
  (setf (alist-get 'oxfmt apheleia-formatters)
        '("apheleia-npx" "oxfmt" "--stdin-filepath" filepath))

  (defun my/oxfmt-project-root ()
    "Return the directory containing .oxfmtrc.json(c) above `default-directory'."
    (locate-dominating-file
     default-directory
     (lambda (dir)
       (or (file-exists-p (expand-file-name ".oxfmtrc.json" dir))
           (file-exists-p (expand-file-name ".oxfmtrc.jsonc" dir))))))

  (defun my/js-ts-pick-formatter ()
    "Select oxfmt if the project has an oxfmt config, otherwise prettier."
    (when (and (derived-mode-p 'typescript-ts-mode 'tsx-ts-mode
                               'js-ts-mode 'js-mode
                               'json-ts-mode 'json-mode)
               (my/oxfmt-project-root))
      (setq-local apheleia-formatter '(oxfmt))))

  (dolist (hook '(typescript-ts-mode-hook
                  tsx-ts-mode-hook
                  js-ts-mode-hook
                  js-mode-hook
                  json-ts-mode-hook
                  json-mode-hook))
    (add-hook hook #'my/js-ts-pick-formatter))

  ;; Apply to buffers already open when init.el is (re-)evaluated, so a
  ;; daemon restart isn't required during interactive config edits.
  (dolist (buf (buffer-list))
    (with-current-buffer buf
      (my/js-ts-pick-formatter)))

  (setf (alist-get 'typescript-ts-mode apheleia-mode-alist) '(prettier))
  (setf (alist-get 'tsx-ts-mode apheleia-mode-alist) '(prettier))
  (setf (alist-get 'js-ts-mode apheleia-mode-alist) '(prettier))
  (setf (alist-get 'js-mode apheleia-mode-alist) '(prettier))
  (setf (alist-get 'json-ts-mode apheleia-mode-alist) '(prettier))
  (setf (alist-get 'json-mode apheleia-mode-alist) '(prettier))
  ;; Ruff
  (setf (alist-get 'ruff apheleia-formatters)
        '("ruff" "format" "--stdin-filename" filepath "-"))
  (setf (alist-get 'python-ts-mode apheleia-mode-alist) '(ruff))
  (setf (alist-get 'python-mode apheleia-mode-alist) '(ruff)))

;; ============================================================================
;; Version Control
;; ============================================================================

(leaf magit
  :ensure t
  :bind
  (("C-x g"   . magit-status)
   ("C-x M-g" . magit-dispatch))
  :setq
  (magit-display-buffer-function . #'magit-display-buffer-same-window-except-diff-v1)
  :config
  (magit-add-section-hook 'magit-status-sections-hook
                          'magit-insert-worktrees
                          'magit-insert-stashes))

(leaf git-gutter
  :ensure t
  :hook (prog-mode-hook . git-gutter-mode)
  :setq
  (git-gutter:update-interval . 2)
  :blackout t)

(leaf git-link
  :ensure t
  :bind
  (("C-c g l" . git-link)
   ("C-c g c" . git-link-commit)
   ("C-c g h" . git-link-homepage))
  :setq
  (git-link-use-commit . t))

(defun my/open-pr-for-current-line ()
  "Open the GitHub PR for the current line."
  (interactive)
  (let* ((line-number (line-number-at-pos))
         (file-name (buffer-file-name))
         (commit-hash
          (string-trim
           (shell-command-to-string
            (format "git blame -L %d,%d --porcelain %s | head -n 1 | cut -d ' ' -f 1"
                    line-number line-number file-name)))))
    (if (and commit-hash
             (not (string-empty-p commit-hash))
             (not (string-match-p "^0+$" commit-hash)))
        (shell-command (format "~/.config/scripts/bin/git-open-pr %s" commit-hash))
      (message "No commit found for this line (uncommitted changes?)"))))

(global-set-key (kbd "C-c g p") #'my/open-pr-for-current-line)

;; ============================================================================
;; Project Management
;; ============================================================================

(leaf project
  :bind
  (("C-x p f" . project-find-file)
   ("C-x p p" . project-switch-project)
   ("C-x p g" . project-find-regexp)
   ("C-x p d" . project-dired)))

;; ============================================================================
;; Syntax Check (flymake)
;; ============================================================================

(leaf flymake
  :hook (prog-mode-hook . flymake-mode)
  :bind
  (("M-g f"   . consult-flymake)
   ("C-c e n" . flymake-goto-next-error)
   ("C-c e p" . flymake-goto-prev-error))
  :config
  (set-face-attribute 'flymake-error nil
                      :foreground "red"
                      :weight 'bold
                      :underline '(:style wave :color "red"))
  (set-face-attribute 'flymake-warning nil
                      :foreground "yellow"
                      :weight 'bold
                      :underline '(:style wave :color "yellow"))
  (set-face-attribute 'flymake-note nil
                      :underline '(:style wave :color "green")))

;; ============================================================================
;; Compilation
;; ============================================================================

(leaf compile
  :bind
  (compilation-mode-map
   ("q" . quit-window)))

;; ============================================================================
;; Editing Enhancement
;; ============================================================================

(leaf which-key
  :ensure t
  :hook (after-init-hook . which-key-mode)
  :setq
  (which-key-idle-delay . 0.5)
  (which-key-idle-secondary-delay . 0.1)
  :blackout t)

(leaf rainbow-delimiters
  :ensure t
  :hook (prog-mode-hook . rainbow-delimiters-mode))

(leaf undo-fu
  :ensure t
  :bind
  (("C-/" . undo-fu-only-undo)
   ("C-?" . undo-fu-only-redo)))

(leaf mwim
  :ensure t
  :bind
  (("C-a" . mwim-beginning-of-code-or-line)
   ("C-e" . mwim-end-of-code-or-line)))

(leaf avy
  :ensure t
  :bind
  (("M-j"   . avy-goto-char-timer)
   ("M-g l" . avy-goto-line)))

(leaf expand-region
  :ensure t
  :commands er/expand-region er/contract-region
  :bind
  (("C--" . er/contract-region))
  :init
  (defun my/set-mark-or-expand-region ()
    "If mark is not active, set mark. Otherwise, expand region."
    (interactive)
    (if (eq last-command this-command)
        (er/expand-region 1)
      (set-mark-command nil)))
  (global-set-key (kbd "C-SPC") 'my/set-mark-or-expand-region)
  (global-set-key (kbd "C-@") 'my/set-mark-or-expand-region)
  :config
  (setq expand-region-contract-fast-key "-"
        expand-region-reset-fast-key "0"))

(leaf wgrep
  :ensure t
  :setq
  (wgrep-auto-save-buffer . t)
  (wgrep-change-readonly-file . t))

(leaf yasnippet
  :ensure t
  :hook (after-init-hook . yas-global-mode)
  :bind
  (yas-minor-mode-map
   ("C-c y e" . yas-expand)
   ("C-c y n" . yas-new-snippet)
   ("C-c y v" . yas-visit-snippet-file)
   ("C-c y i" . yas-insert-snippet))
  :blackout yas-minor-mode)

(leaf yasnippet-snippets
  :ensure t
  :after yasnippet)

;; ============================================================================
;; GitHub Copilot
;; ============================================================================

(leaf editorconfig
  :ensure t
  :hook (after-init-hook . editorconfig-mode)
  :blackout t)

(with-eval-after-load 'corfu
  (unless (fboundp 'corfu--popup-p)
    (defun corfu--popup-p ()
      "Return non-nil if corfu popup is visible."
      (and (boundp 'corfu--frame)
           corfu--frame
           (frame-visible-p corfu--frame)))))

(leaf copilot
  :ensure t
  :hook (prog-mode-hook . copilot-mode)
  :bind
  (copilot-completion-map
   ("<tab>"   . copilot-accept-completion)
   ("TAB"     . copilot-accept-completion)
   ("C-<tab>" . copilot-accept-completion-by-word)
   ("M-<tab>" . copilot-accept-completion-by-line)
   ("M-n"     . copilot-next-completion)
   ("M-p"     . copilot-previous-completion)
   ("C-g"     . copilot-clear-overlay))
  :setq
  (copilot-idle-delay . 0.3)
  (copilot-max-char . 5000000)
  (copilot-indent-offset-warning-disable . t)
  :config
  (add-to-list 'copilot-disable-predicates
               (lambda () (member major-mode '(shell-mode eshell-mode vterm-mode term-mode))))
  (add-to-list 'copilot-disable-predicates
               (lambda () (use-region-p)))
  (add-to-list 'copilot-disable-predicates
               (lambda () (and (fboundp 'corfu--popup-p) (corfu--popup-p))))
  (add-to-list 'copilot-major-mode-alist '("typescript-ts" . "typescript"))
  (add-to-list 'copilot-major-mode-alist '("tsx-ts" . "typescriptreact"))
  (add-to-list 'copilot-major-mode-alist '("js-ts" . "javascript"))
  (add-to-list 'copilot-major-mode-alist '("go-ts" . "go"))
  (add-to-list 'copilot-major-mode-alist '("python-ts" . "python"))
  (add-to-list 'copilot-major-mode-alist '("rust-ts" . "rust"))
  (add-to-list 'copilot-major-mode-alist '("json-ts" . "json"))
  (add-to-list 'copilot-major-mode-alist '("yaml-ts" . "yaml"))
  (add-to-list 'copilot-major-mode-alist '("swift" . "swift"))
  (add-to-list 'copilot-major-mode-alist '("java" . "java"))
  (add-to-list 'copilot-major-mode-alist '("kotlin" . "kotlin")))

;; ============================================================================
;; Yagi (AI Assistant)
;; ============================================================================

(leaf yagi
  :vc (:url "https://github.com/knwoop/emacs-yagi")
  :setq ((yagi-model . "anthropic"))
  :global-minor-mode yagi-mode)

;; ============================================================================
;; Muxac (Claude Code session viewer)
;; ============================================================================

(defun muxac--sessions ()
  "Return list of muxac sessions as alist."
  (let ((output (shell-command-to-string "muxac list --json 2>/dev/null")))
    (if (string-empty-p output) nil
      (let ((parsed (json-read-from-string output)))
        (append (alist-get 'sessions parsed) nil)))))

(defun muxac-list ()
  "List muxac sessions and switch to the selected one like prefix-s."
  (interactive)
  (let* ((sessions (muxac--sessions))
         (candidates
          (mapcar (lambda (s)
                    (let-alist s
                      (cons (format "%-10s %-30s %s" .status .name .directory) s)))
                  sessions))
         (selected (completing-read "muxac session: " candidates nil t)))
    (when-let ((session (cdr (assoc selected candidates))))
      (let-alist session
        (unless (zerop (call-process "tmux" nil nil nil "has-session" "-t" .name))
          (call-process "tmux" nil nil nil
                        "new-session" "-d" "-s" .name
                        (format "muxac attach --name %s --dir %s"
                                (shell-quote-argument .name)
                                (shell-quote-argument .directory))))
        (call-process "tmux" nil nil nil "switch-client" "-t" .name)))))

(global-set-key (kbd "C-c m l") #'muxac-list)

;; ============================================================================
;; Beads (bd issue -> tmux session)
;; ============================================================================

;; Search the current repo's beads issues with bd-grep, read the picked one,
;; then RET switches tmux to its epic's plan/work session like prefix-s.
;; /bd-dev and /bd-go record `{plan,work}_worktree' (relative to the main
;; repo root) and `{plan,work}_session' in the epic's metadata.

(defun my/bd--repo-root ()
  "Main repo root of `default-directory', resolved through worktrees."
  (let* ((common (ignore-errors
                   (car (process-lines "git" "rev-parse" "--path-format=absolute"
                                       "--git-common-dir"))))
         (root (and common (file-name-directory (directory-file-name common)))))
    (unless root (user-error "Not in a git repository"))
    (unless (file-directory-p (expand-file-name ".beads" root))
      (user-error "No .beads in %s" root))
    root))

(defun my/bd--grep (root pattern)
  "Return bd-grep hits in ROOT for PATTERN as lists of TSV fields."
  (let ((err (make-temp-file "bd-grep")))
    (unwind-protect
        (with-temp-buffer
          (pcase (call-process "bd-grep" nil (list t err) nil "-C" root "--" pattern)
            (0 (mapcar (lambda (l) (split-string l "\t"))
                       (split-string (buffer-string) "\n" t)))
            (1 nil)
            (_ (erase-buffer)
               (insert-file-contents err)
               (error "bd-grep: %s" (string-trim (buffer-string))))))
      (delete-file err))))

(defun my/bd--show (root id)
  "Return issue ID in ROOT as an alist."
  (with-temp-buffer
    (unless (zerop (call-process "bd" nil '(t nil) nil
                                 "-C" root "--readonly" "show" id "--json"))
      (error "bd show %s failed" id))
    (let ((data (json-parse-string (buffer-string) :object-type 'alist
                                   :null-object nil :false-object nil)))
      (if (vectorp data)
          (aref data 0)
        (error "bd show %s: %s" id (alist-get 'error data))))))

(defun my/bd--epic (root id)
  "Return the top-level issue above ID in ROOT."
  (let ((issue (my/bd--show root id)))
    (while-let ((parent (alist-get 'parent issue)))
      (setq issue (my/bd--show root parent)))
    issue))

(defun my/bd--tmux-client ()
  "Name of the tmux client showing this frame, or nil to let tmux pick."
  (when-let* ((tty (frame-parameter nil 'tty))
              (session (seq-some
                        (lambda (line)
                          (pcase (split-string line "\t")
                            (`(,pane-tty ,name) (and (equal pane-tty tty) name))))
                        (process-lines "tmux" "list-panes" "-a"
                                       "-F" "#{pane_tty}\t#{session_name}"))))
    (car (process-lines "tmux" "list-clients" "-t" (concat "=" session)
                        "-F" "#{client_name}"))))

(defun my/bd--switch-session (session dir)
  "Switch tmux to SESSION, creating it in DIR first if it is gone."
  (unless (zerop (call-process "tmux" nil nil nil "has-session" "-t" (concat "=" session)))
    (unless (file-directory-p dir)
      (user-error "Worktree not found: %s" dir))
    (call-process "tmux" nil nil nil "new-session" "-d" "-s" session "-c" dir))
  (let ((client (my/bd--tmux-client)))
    (unless (zerop (apply #'call-process "tmux" nil nil nil "switch-client"
                          (append (and client (list "-c" client))
                                  (list "-t" (concat "=" session)))))
      (user-error "tmux switch-client to %s failed" session))))

(defun my/bd--open-session (root id)
  "Switch to the plan or work tmux session of issue ID's epic in ROOT."
  (let* ((epic (my/bd--epic root id))
         (meta (alist-get 'metadata epic))
         ;; A child issue is implemented in the work worktree; an epic is
         ;; planned in the plan worktree.  Offer the likely one first.
         (kinds (seq-filter (lambda (k) (alist-get (intern (concat k "_session")) meta))
                            (if (equal id (alist-get 'id epic))
                                '("plan" "work")
                              '("work" "plan"))))
         (kind (pcase kinds
                 ('() (user-error "%s has no session metadata" (alist-get 'id epic)))
                 (`(,only) only)
                 (_ (completing-read "Session: " kinds nil t nil nil (car kinds))))))
    (my/bd--switch-session
     (alist-get (intern (concat kind "_session")) meta)
     (expand-file-name (alist-get (intern (concat kind "_worktree")) meta) root))))

(defvar-local my/bd--issue nil
  "(ROOT . ID) of the issue shown in a `my/bd-issue-mode' buffer.")

(define-derived-mode my/bd-issue-mode special-mode "bd-issue"
  "Major mode for a beads issue rendered by `bd show'.
\{my/bd-issue-mode-map}"
  ;; `bd show' marks sections with all-caps headings (DESCRIPTION, COMMENTS, ...).
  (setq-local font-lock-defaults '((("^[A-Z][A-Z ]+$" . 'bold)) t))
  (setq-local revert-buffer-function #'my/bd--issue-revert))

(keymap-set my/bd-issue-mode-map "RET" #'my/bd-issue-open-session)

(defun my/bd--issue-revert (&rest _)
  "Re-render the issue of this buffer with `bd show'."
  (let ((inhibit-read-only t)
        (root (car my/bd--issue))
        (id (cdr my/bd--issue)))
    (erase-buffer)
    (unless (zerop (call-process "bd" nil '(t nil) nil "-C" root "--readonly" "show" id))
      (error "bd show %s failed" id))
    (goto-char (point-min))))

(defun my/bd-issue-open-session ()
  "Switch to the tmux session of the issue shown in this buffer."
  (interactive)
  (my/bd--open-session (car my/bd--issue) (cdr my/bd--issue)))

(defun my/bd--display-issue (root id)
  "Show issue ID of ROOT in a `my/bd-issue-mode' buffer."
  (let ((buf (get-buffer-create (format "*bd: %s*" id))))
    (with-current-buffer buf
      (my/bd-issue-mode)
      (setq my/bd--issue (cons root id))
      (revert-buffer))
    (pop-to-buffer-same-window buf)))

(defun my/bd--read-issue (prompt candidates)
  "Read one of CANDIDATES, an alist of (DISPLAY . ID), keeping their order."
  (let ((table (lambda (string pred action)
                 (if (eq action 'metadata)
                     '(metadata (display-sort-function . identity))
                   (complete-with-action action candidates string pred)))))
    (cdr (assoc (completing-read prompt table nil t) candidates))))

(defun my/bd-grep-issue (pattern)
  "Full-text search beads issues for PATTERN and show the selected one.
In the issue buffer, RET switches to its epic's plan or work session."
  (interactive "sbd-grep: ")
  (let* ((root (my/bd--repo-root))
         (hits (or (my/bd--grep root pattern)
                   (user-error "No issues match %s" pattern))))
    (my/bd--display-issue
     root
     (my/bd--read-issue
      "Issue: "
      (mapcar (pcase-lambda (`(,id ,status ,title ,_field ,snippet))
                (cons (format "%-20s %-11s %s  %s"
                              id status title (propertize snippet 'face 'shadow))
                      id))
              hits)))))

(defvar orderless-matching-styles)

(defun my/bd--date (timestamp)
  "Local YYYY-MM-DD of bd's RFC 3339 TIMESTAMP, or blanks when missing."
  (if timestamp
      (format-time-string "%Y-%m-%d" (date-to-time timestamp))
    (make-string 10 ?\s)))

(defun my/bd-find-issue ()
  "Fuzzy-find a beads issue among all issues, most recently updated first.
Type to narrow like fzf; in the issue buffer, RET switches to its epic's
plan or work session."
  (interactive)
  (let* ((root (my/bd--repo-root))
         (issues (with-temp-buffer
                   (unless (zerop (call-process "bd" nil '(t nil) nil "-C" root "--readonly"
                                                "list" "--all" "--limit" "0"
                                                "--sort" "updated" "--json"))
                     (error "bd list failed"))
                   (json-parse-string (buffer-string) :object-type 'alist
                                      :null-object nil :false-object nil)))
         (candidates
          (mapcar (lambda (issue)
                    (let-alist issue
                      (cons (format "%-20s %-11s %s  %s"
                                    .id .status
                                    (propertize (format "%s %s"
                                                        (my/bd--date .created_at)
                                                        (my/bd--date .updated_at))
                                                'face 'shadow)
                                    .title)
                            .id)))
                  issues))
         ;; Let every space-separated word also match as a subsequence, fzf style.
         (orderless-matching-styles '(orderless-literal orderless-regexp orderless-flex)))
    (my/bd--display-issue root (my/bd--read-issue "Issue: " candidates))))

(global-set-key (kbd "C-c b f") #'my/bd-find-issue)
(global-set-key (kbd "C-c b s") #'my/bd-grep-issue)

;; ============================================================================
;; Terminal / Shell
;; ============================================================================

(leaf vterm
  :ensure t
  :commands vterm
  :setq
  (vterm-max-scrollback . 10000)
  (vterm-buffer-name-string . "vterm: %s"))

;; ============================================================================
;; Key Bindings
;; ============================================================================

(leaf *keybindings
  :config
  (windmove-default-keybindings)
  (global-set-key (kbd "M-o") 'other-window)
  (global-set-key (kbd "C-x k") 'kill-current-buffer)

  (defun my/copy-file-path ()
    "Copy the current buffer's file path relative to project root."
    (interactive)
    (if-let ((path (buffer-file-name)))
        (let* ((root (or (when (project-current)
                           (project-root (project-current)))
                         default-directory))
               (relative (file-relative-name path root)))
          (kill-new relative)
          (message "Copied: %s" relative))
      (message "Buffer is not visiting a file")))

  (defun my/copy-file-name ()
    "Copy the current buffer's file name to clipboard."
    (interactive)
    (if-let ((path (buffer-file-name)))
        (let ((name (file-name-nondirectory path)))
          (kill-new name)
          (message "Copied: %s" name))
      (message "Buffer is not visiting a file")))

  (defun my/open-in-finder ()
    "Open the current file's directory in Finder."
    (interactive)
    (let ((dir (if buffer-file-name
                   (file-name-directory buffer-file-name)
                 default-directory)))
      (shell-command (concat "open " (shell-quote-argument dir)))))

  (global-set-key (kbd "C-c f p") 'my/copy-file-path)
  (global-set-key (kbd "C-c f n") 'my/copy-file-name)
  (defun my/open-downloads ()
    "Open the Downloads directory in Finder."
    (interactive)
    (shell-command "open ~/Downloads"))

  (global-set-key (kbd "C-c f o") 'my/open-in-finder)
  (global-set-key (kbd "C-c f d") 'my/open-downloads)
  (global-set-key (kbd "C-c /") 'comment-or-uncomment-region)
  (global-set-key (kbd "C-c c t") 'copilot-mode)
  (global-set-key (kbd "C-c c c") 'copilot-complete)
  (global-set-key (kbd "C-c c d") 'copilot-diagnose))

;; ============================================================================
;; Quick Note
;; ============================================================================

;; Quick Note
(defvar my/note-directory "~/Library/Mobile Documents/com~apple~CloudDocs/Obsidian Vault/")

(defun my/note-categories ()
  "Get list of category directories."
  (when (file-directory-p my/note-directory)
    (seq-filter
     (lambda (f)
       (and (file-directory-p (expand-file-name f my/note-directory))
            (not (string-prefix-p "." f))))
     (directory-files my/note-directory nil "^[^.]"))))

(defun my/note-new ()
  "Create new note with timestamp in category."
  (interactive)
  (unless (file-exists-p my/note-directory)
    (make-directory my/note-directory t))
  (let* ((categories (my/note-categories))
         (category (completing-read "Category (or new): " categories nil nil))
         (category (if (string-empty-p category) "inbox" category))
         (title (read-string "Title: "))
         (title (if (string-empty-p title) "untitled" title))
         (slug (string-trim (replace-regexp-in-string "[^a-zA-Z0-9]+" "-" (downcase title)) "-"))
         (dir (expand-file-name category my/note-directory))
         (filename (format "%s/%s-%s.md"
                           dir
                           (format-time-string "%Y%m%d")
                           slug)))
    (make-directory dir t)
    (find-file filename)
    (insert (format "# %s\n\nCreated: %s\n\n" title (format-time-string "%Y-%m-%d %H:%M")))))

(defun my/note-find ()
  "Find note or directory with consult."
  (interactive)
  (consult-find my/note-directory))

(defun my/note-search ()
  "Search note content."
  (interactive)
  (consult-ripgrep my/note-directory))

(defun my/note-search-category ()
  "Search notes in specific category."
  (interactive)
  (let* ((categories (my/note-categories))
         (category (completing-read "Category: " categories nil t))
         (dir (expand-file-name category my/note-directory)))
    (consult-ripgrep dir)))

(global-set-key (kbd "C-c n n") #'my/note-new)
(global-set-key (kbd "C-c n f") #'my/note-find)
(global-set-key (kbd "C-c n s") #'my/note-search)
(global-set-key (kbd "C-c n c") #'my/note-search-category)

;; ============================================================================
;; Local Configuration
;; ============================================================================

(let ((local-config (locate-user-emacs-file "local.el")))
  (when (file-exists-p local-config)
    (load local-config)))

(provide 'init)
;;; init.el ends here
