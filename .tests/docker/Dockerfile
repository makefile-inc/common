FROM alpine:3.24

ARG FIRST_ARG="${FIRST_ARG:-default}"
ARG SECOND_ARG="${SECOND_ARG:-default}"

ENV FIRST="${FIRST_ARG}"
ENV SECOND="${SECOND_ARG}"

COPY ./file.txt /file.txt

RUN echo "$FIRST" > /first && echo "$SECOND" > /second
