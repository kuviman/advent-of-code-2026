#lang racket

(define part1 (make-parameter true))
(define input-file
  (command-line
    #:once-each
    [("--part1") "Solve part 1"
     (part1 true)]
    [("--part2") "Solve part 2"
     (part1 false)]
    #:args ([input-file "example"])
    (format "~a.txt" input-file)))
(set! part1 (part1))
(set! input-file (format "src/day04/~a" input-file))

(define input (file->string input-file))

;; (println (list (part1) input))

(define lines (string-split input))
(cond [(not part1) (set! lines (list (apply string-append lines)))])

(define answer 0)
(for ([pattern lines] [i (in-naturals 1)])
  (let/ec pattern-solved
    (for ([program-length (in-inclusive-range 1 (string-length pattern))])
      (let/ec try-next-program-length
        ;; (printf "trying length ~a for ~a\n" program-length pattern)
        (for ([i (in-range program-length)])
          (define c null)
          (for ([pos (in-range i (string-length pattern) program-length)])
            (let/ec next-pattern-c
              (define pattern-c (string-ref pattern pos))
              (cond
                [(equal? pattern-c #\?)
                 (next-pattern-c)]
                [(equal? c null)
                 (set! c pattern-c)]
                [(not (equal? c pattern-c))
                 ;; (printf "~v != ~v at ~v\n" c pattern-c pos)
                 (try-next-program-length)])
              )))
        (printf "answer for #~a: ~a = ~a\n" i pattern program-length)
        (set! answer (+ answer program-length))
        (pattern-solved)))))

(printf "answer = ~a\n" answer)
