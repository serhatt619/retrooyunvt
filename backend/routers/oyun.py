from routers.katalog import RESOURCES, resource_router

router = resource_router("oyunlar", RESOURCES["oyunlar"], legacy=True)
