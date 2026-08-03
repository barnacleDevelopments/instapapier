;;; read-later-utils.el --- Description -*- lexical-binding: t; -*-
;;
;; Copyright (C) 2026 Devin Davis
;;
;; Author: Devin Davis <devin@devdeveloper.ca>
;; Maintainer: Devin Davis <devin@devdeveloper.ca>
;;
;; This file is not part of GNU Emacs.
;;
;;; Commentary:
;;
;;  Description
;;
;;; Code:
(require 'read-later-globals)
(require 'read-later-api)

(defun read-later-add-url (url)
  "Add URL to Instapaper account asynchronously."
  (message "Adding to Instapaper...")
  (read-later-api-simple-request 'simple-add
                                 :params `((url . ,url))
                                 :callback (lambda (result)
                                             (if (plist-get result :success)
                                                 (message "✓ Added to Instapaper: %s" url)
                                               (message "✗ %s" (plist-get result :message))))))

(defun read-later-check-bookmarks-buffer (callback)
  "Check if the *Read-Later Bookmarks* buffer exists and call CALLBACK inside."
  (unless (and (get-buffer "*Read-Later Bookmarks*")
               (derived-mode-p 'read-later-mode))
    (user-error "This command only works in read-later-mode"))
  (with-current-buffer "*Read-Later Bookmarks*"
    (funcall callback (current-buffer))))

(defun read-later--reasoning-p (key)
  "Return non-nil if KEY represents reasoning or thinking content."
  (and (symbolp key)
       (or (memq key '(reasoning :reasoning thinking :thinking reasoning_content :reasoning_content))
           (string-match-p "reasoning\\|thinking" (symbol-name key)))))

(defun read-later--stream-to-buffer (prompt)
  "Send PROMPT to gptel and stream the result into a new buffer."
  (interactive "sPrompt: ")
  (let* ((buffer-name "*Read Later Bookmark Summary*")
         (out-buf (get-buffer-create buffer-name)))
    (with-current-buffer out-buf
      (let ((inhibit-read-only t))
        (erase-buffer))
      (special-mode))
    (display-buffer out-buf)
    (gptel-request prompt
      :stream t
      :context out-buf
      :callback
      (lambda (response info)
        (let ((buf (plist-get info :context)))
          (cond
           ((stringp response)
            (when (buffer-live-p buf)
              (with-current-buffer buf
                (let ((inhibit-read-only t))
                  (goto-char (point-max))
                  (insert response)))))
           ((consp response)
            (unless (read-later--reasoning-p (car response))
              (when (buffer-live-p buf)
                (let ((text (cond ((stringp (cdr response)) (cdr response))
                                  ((stringp (car response)) (car response)))))
                  (when text
                    (with-current-buffer buf
                      (let ((inhibit-read-only t))
                        (goto-char (point-max))
                        (insert text))))))))
           ((plist-get info :error)
            (message "gptel-request failed: %s"
                     (or (plist-get info :error) (plist-get info :status))))
           ((memq response '(abort :abort))
            (message "gptel-request aborted"))
           ((or (eq response t) (null response))
            (when (buffer-live-p buf)
              (message "Response finished in %s" (buffer-name buf))))
           (t
            (let ((status (plist-get info :status)))
              (if (and (stringp status) (string-match-p "200" status))
                  (when (buffer-live-p buf)
                    (message "Response finished in %s" (buffer-name buf)))
                (message "gptel-request failed: %s" status))))))))))

(defun read-later--html-to-text (html)
  "Convert an HTML string to plain text."
  (with-temp-buffer
    (insert html)
    (let ((dom (libxml-parse-html-region (point-min) (point-max))))
      (string-trim (dom-texts dom " ")))))

(provide 'read-later-utils)
;;; read-later-utils.el ends here
