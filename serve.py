#!/usr/bin/env python3
"""Serveur local du démonstrateur : python3 serve.py [port]  (défaut 8765), puis http://127.0.0.1:8765/
Sert le dossier web/ sans cache navigateur, pour voir tout de suite chaque modèle refabriqué."""
import functools, http.server, os, sys


class NoCache(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".glb": "model/gltf-binary"}

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self):
        # modèles : envoie la version .gz pré-compressée si le navigateur accepte gzip
        path = self.translate_path(self.path.split("?")[0])
        if path.endswith(".glb") and "gzip" in self.headers.get("Accept-Encoding", "") and os.path.exists(path + ".gz"):
            data = open(path + ".gz", "rb").read()
            self.send_response(200)
            self.send_header("Content-Type", "model/gltf-binary")
            self.send_header("Content-Encoding", "gzip")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
            return
        super().do_GET()


port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
web = os.path.join(os.path.dirname(os.path.abspath(__file__)), "web")
http.server.ThreadingHTTPServer(("127.0.0.1", port), functools.partial(NoCache, directory=web)).serve_forever()
