"""Smoke/security regression for the local FastAPI code. No cloud calls made."""
import os
import sys
from pathlib import Path
import tempfile
import unittest

BACKEND = Path(__file__).resolve().parents[1] / 'sistema_raiz' / 'backend_python'
sys.path.insert(0, str(BACKEND))
_tmp = tempfile.TemporaryDirectory(prefix='raiz_tests_')
os.environ['DATABASE_URL'] = 'sqlite:///' + str(Path(_tmp.name) / 'smoke.db')
from fastapi.testclient import TestClient
from main import app
from database import SessionLocal
from models import Usuario

class TestApiLocal(unittest.TestCase):
    @classmethod
    def setUpClass(cls): cls.client = TestClient(app)

    def login(self, email='contato@floraverde.com', password='123456'):
        r=self.client.post('/api/auth/login',json={'email':email,'password':password})
        self.assertEqual(r.status_code,200,r.text)
        return r.json()['access_token']

    def test_register_hash_and_token(self):
        r=self.client.post('/api/auth/register',json={'nome':'Pessoa Teste','email':'teste+seguranca@raiz.local','password':'segura123','role':'cliente'})
        self.assertEqual(r.status_code,200,r.text)
        with SessionLocal() as db:
            u=db.query(Usuario).filter(Usuario.email=='teste+seguranca@raiz.local').first()
            self.assertTrue(u.senha_hash.startswith('pbkdf2_sha256$'))
            self.assertNotIn('segura123',u.senha_hash)
        token=self.login('teste+seguranca@raiz.local','segura123')
        self.assertTrue(token.startswith('raiz_token_'))
        self.assertNotIn(r.json()['id'],token)

    def test_privilege_escalation_prevented(self):
        r=self.client.post('/api/auth/register',json={'nome':'Invasor','email':'invasor@raiz.local','password':'segura123','role':'admin'})
        self.assertEqual(r.status_code,403,r.text)
        self.assertEqual(self.client.get('/api/admin/dashboard',headers={'X-User-Role':'admin'}).status_code,401)
        self.assertEqual(self.client.get('/api/admin/dashboard',headers={'Authorization':'Bearer raiz_token_a0000000-0000-0000-0000-000000000001'}).status_code,401)
        seller=self.login()
        self.assertEqual(self.client.get('/api/admin/dashboard',headers={'Authorization':'Bearer '+seller,'X-User-Role':'admin'}).status_code,403)
        admin=self.login('admin@raizmarketplace.com')
        self.assertEqual(self.client.get('/api/admin/dashboard',headers={'Authorization':'Bearer '+admin}).status_code,200)

    def test_local_product_crud_with_real_token(self):
        seller=self.login()
        headers={'Authorization':'Bearer '+seller}
        data={'nome':'Muda de manjericao','categoria':'plantas','preco':8.9,'estoque':12,'descricao':'Vaso pequeno'}
        created=self.client.post('/api/vendedor/produtos',headers=headers,json=data)
        self.assertEqual(created.status_code,200,created.text)
        id=created.json()['id']
        read=self.client.get('/api/cliente/produtos/'+str(id));self.assertEqual(read.status_code,200)
        changed=self.client.put('/api/vendedor/produtos/'+str(id),headers=headers,json={'preco':9.9,'estoque':8})
        self.assertEqual(changed.status_code,200)
        self.assertEqual(changed.json()['estoque'],8)
        removed=self.client.delete('/api/vendedor/produtos/'+str(id),headers=headers)
        self.assertEqual(removed.status_code,200)
        self.assertEqual(self.client.get('/api/cliente/produtos/'+str(id)).status_code,404)

if __name__=='__main__': unittest.main()
