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

(defun read-later--stream-to-buffer (prompt)
  "Send PROMPT to gptel and stream the result into a new buffer."
  (interactive "sPrompt: ")
  (let* ((buffer-name "*Read Later Bookmark Summary*")
         (out-buf (get-buffer-create buffer-name)))
    (with-current-buffer out-buf
      (erase-buffer)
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
           ((eq response t)
            (message "Response finished in %s" (buffer-name buf)))
           (t
            (message "gptel-request failed: %s" (plist-get info :status)))))))))

(defun read-later--html-to-text (html)
  "Convert an HTML string to plain text."
  (with-temp-buffer
    (insert html)
    (let ((dom (libxml-parse-html-region (point-min) (point-max))))
      (string-trim (dom-texts dom " ")))))

(provide 'read-later-utils)
;;; read-later-utils.el ends here
