from app import create_app

if __name__ == "__main__":
    # Localhost only: there is no authentication until Phase 6.
    create_app().run(host="127.0.0.1", port=5000, debug=False)
