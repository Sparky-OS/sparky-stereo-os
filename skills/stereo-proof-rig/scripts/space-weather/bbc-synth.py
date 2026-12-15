#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""A stand-in for the BBC's weather broker that makes up one observation and one forecast for a public place, in the form
the Weather Report's BBC source reads (ion_bbcukmet.cpp readObservationData, readForecast), on 127.0.0.1:443 over HTTPS.
The place's published coordinates go in the answer's station, as the BBC's do, so the widget's own night rule
(Ion::isNightTime, KHolidays sun events) and the space weather lookup both see that place. Every request is logged.
Usage: bbc-synth.py CERT KEY LOG READY PLACE CONDITION WHEN
  PLACE: tromso, reykjavik, brasilia, ushuaia (published coordinates, as row 857's study used them)
  CONDITION: the BBC's words, for example "Clear Sky", "Light Cloud", "Thick Cloud", "Sunny"
  WHEN: night or day: the observation's time today (UTC) at which the place's sun is down or up
"""
import json
import ssl
import sys
import time
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

cert, key, log, ready, place, condition, when = sys.argv[1:8]
PLACES = {
    # name, latitude, longitude, an hour (UTC) of night and of day in mid-December
    'tromso': ('Tromsø', 69.6492, 18.9553, 0, None),      # polar night: no hour of day in December
    'reykjavik': ('Reykjavík', 64.1466, -21.9426, 2, 13),
    'brasilia': ('Brasília', -15.7939, -47.8828, 3, 15),
    'ushuaia': ('Ushuaia', -54.8019, -68.3030, 5, 18),
}
name, lat, lon, night_hour, day_hour = PLACES[place]
hour = night_hour if when == 'night' else day_hour
today = datetime.now(timezone.utc).date()
stamp = datetime(today.year, today.month, today.day, hour, 0, tzinfo=timezone.utc)
OBSERVATION = json.dumps({
    'station': {'name': name, 'latitude': lat, 'longitude': lon},
    'observations': [{'updateTimestamp': stamp.strftime('%Y-%m-%dT%H:%M:%S+00:00'), 'localDate': today.isoformat(),
                      'localTime': stamp.strftime('%H:%M'), 'weatherTypeText': condition, 'temperature': {'C': -4},
                      'humidityPercent': 80, 'pressureMb': 1012, 'pressureDirection': 'Rising',
                      'wind': {'windSpeedMph': 4, 'windDirectionAbbreviation': 'N'}, 'visibility': 'Good'}],
}).encode()
FORECAST = json.dumps({
    'isNight': when == 'night',
    'forecasts': [{'summary': {'report': {'localDate': today.isoformat(), 'weatherTypeText': condition, 'minTempC': -6,
                                          'maxTempC': -2, 'precipitationProbabilityInPercent': 5, 'windSpeedKph': 7,
                                          'windDirectionAbbreviation': 'N'}}}],
}).encode()


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        status, body = 404, b'{}'
        if self.path.startswith('/en/observation/'):
            status, body = 200, OBSERVATION
        elif self.path.startswith('/en/forecast/aggregated/'):
            status, body = 200, FORECAST
        with open(log, 'a') as f:
            f.write(json.dumps({'t': round(time.time(), 3), 'host': self.headers.get('Host', ''), 'path': self.path,
                                'status': status}) + '\n')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)


server = ThreadingHTTPServer(('127.0.0.2', 443), Handler)
context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.load_cert_chain(cert, key)
server.socket = context.wrap_socket(server.socket, server_side=True)
Path(ready).touch()
server.serve_forever()
